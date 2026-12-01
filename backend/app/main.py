"""Punto de arranque de la API de UniArrienda."""
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from sqlalchemy.exc import DataError, IntegrityError

from app.adaptadores.entrada import (
    rutas_admin, rutas_fotos, rutas_ia, rutas_inmuebles, rutas_solicitudes, rutas_usuarios,
)
from app.dominio.errores import Conflicto, ErrorDominio, NoAutorizado, NoEncontrado
from app.infraestructura.base_datos import crear_tablas
from app.infraestructura.config import obtener_config
from app.infraestructura.metricas import ACTIVO as CONTAR_CONSULTAS, ContadorConsultas

app = FastAPI(title="UniArrienda API", version="0.3.0",
              description="Backend con arquitectura hexagonal para la app de arriendos universitarios.")

app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"],
                   expose_headers=["X-Total-Count", "X-Consultas-SQL"])
if CONTAR_CONSULTAS:  # solo en pruebas de carga (CONTAR_CONSULTAS=1)
    app.add_middleware(ContadorConsultas)

crear_tablas()
carpeta_media = Path(obtener_config().carpeta_media)
carpeta_media.mkdir(parents=True, exist_ok=True)
app.mount("/media", StaticFiles(directory=carpeta_media), name="media")

app.include_router(rutas_usuarios.router)
app.include_router(rutas_inmuebles.router)
app.include_router(rutas_fotos.router)
app.include_router(rutas_solicitudes.router)
app.include_router(rutas_admin.router)
app.include_router(rutas_ia.router)


@app.exception_handler(ErrorDominio)
def manejar_error_dominio(_: Request, error: ErrorDominio):
    codigo = 400
    if isinstance(error, NoEncontrado):
        codigo = 404
    elif isinstance(error, NoAutorizado):
        codigo = 401 if "contraseña" in str(error) else 403
    elif isinstance(error, Conflicto):
        codigo = 409
    return JSONResponse(status_code=codigo, content={"detail": str(error)})


# Red de seguridad encontrada con las pruebas de carga: antes estos errores de la base de datos
# llegaban al usuario como "500 Internal Server Error".
@app.exception_handler(IntegrityError)
def manejar_integridad(_: Request, _error: IntegrityError):
    # Dos peticiones simultáneas intentaron crear lo mismo (correo, solicitud o reserva duplicada)
    return JSONResponse(status_code=409, content={
        "detail": "La operación entra en conflicto con otra que se hizo al mismo tiempo. Actualiza e intenta de nuevo."})


@app.exception_handler(DataError)
def manejar_dato_invalido(_: Request, _error: DataError):
    return JSONResponse(status_code=422, content={"detail": "Algún dato es demasiado largo o no tiene un formato válido."})


@app.get("/", tags=["Estado"])
def estado():
    return {"app": "UniArrienda API", "estado": "ok", "documentacion": "/docs"}
