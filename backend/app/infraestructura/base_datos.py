"""Conexión a la base de datos con SQLAlchemy."""
import logging

from sqlalchemy import create_engine, text
from sqlalchemy.orm import DeclarativeBase, sessionmaker

from .config import obtener_config


class Base(DeclarativeBase):
    pass


motor = create_engine(obtener_config().database_url, pool_pre_ping=True)
FabricaSesiones = sessionmaker(bind=motor, autoflush=False, expire_on_commit=False)


def crear_tablas() -> None:
    # Importar los modelos para que SQLAlchemy los registre antes de crear las tablas
    from app.adaptadores.salida import modelos_orm  # noqa: F401
    Base.metadata.create_all(motor)
    _crear_indices()


# Índices agregados después de las pruebas de carga. Usan IF NOT EXISTS para poder aplicarse
# también sobre una base que ya existía (create_all no modifica tablas creadas antes).
INDICES = [
    # Reglas que la base de datos hace cumplir aunque lleguen dos peticiones al mismo tiempo:
    "CREATE UNIQUE INDEX IF NOT EXISTS ux_solicitud_activa ON solicitudes (estudiante_id, inmueble_id) "
    "WHERE estado IN ('pendiente', 'aprobada')",
    "CREATE UNIQUE INDEX IF NOT EXISTS ux_reserva_vigente ON reservas (inmueble_id) "
    "WHERE estado IN ('activa', 'confirmada')",
    # Velocidad de la búsqueda y de los filtros del administrador:
    "CREATE INDEX IF NOT EXISTS ix_inmuebles_busqueda ON inmuebles (estado, disponibilidad, fecha_publicacion)",
    "CREATE INDEX IF NOT EXISTS ix_reservas_estado ON reservas (estado)",
    "CREATE INDEX IF NOT EXISTS ix_pagos_estado ON pagos (estado)",
]


def _crear_indices() -> None:
    for sentencia in INDICES:
        try:
            with motor.begin() as conexion:
                conexion.execute(text(sentencia))
        except Exception as error:  # p. ej. datos viejos duplicados que impiden un índice único
            logging.getLogger("uniarrienda").warning("No se pudo crear el índice: %s (%s)", sentencia[:60], error)
