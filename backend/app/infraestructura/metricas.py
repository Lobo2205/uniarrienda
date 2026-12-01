"""Métrica de diagnóstico: cuántas consultas SQL hace cada petición HTTP.

Solo se activa con la variable de entorno CONTAR_CONSULTAS=1 (pruebas de carga).
La respuesta trae el encabezado `X-Consultas-SQL` con el número de consultas.
Sirve para detectar el problema "N+1": una lista que hace una consulta extra por cada fila.
"""
import os
from contextvars import ContextVar

from sqlalchemy import event
from sqlalchemy.engine import Engine
from starlette.middleware.base import BaseHTTPMiddleware

ACTIVO = os.getenv("CONTAR_CONSULTAS") == "1"
_contador: ContextVar[list | None] = ContextVar("consultas_sql", default=None)


@event.listens_for(Engine, "before_cursor_execute")
def _contar(*_args, **_kw):
    caja = _contador.get()
    if caja is not None:
        caja[0] += 1


class ContadorConsultas(BaseHTTPMiddleware):
    async def dispatch(self, request, call_next):
        caja = [0]
        ficha = _contador.set(caja)
        try:
            respuesta = await call_next(request)
        finally:
            _contador.reset(ficha)
        respuesta.headers["X-Consultas-SQL"] = str(caja[0])
        return respuesta
