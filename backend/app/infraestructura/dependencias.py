"""Raíz de composición: conecta cada puerto con su adaptador.

Es el único lugar que sabe que los repositorios son SQL, los tokens JWT y
la pasarela es Stripe (o la falsa en desarrollo).
"""
from functools import lru_cache
from typing import Iterator

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.adaptadores.salida.almacen_fotos import AlmacenLocal, AlmacenSupabase
from app.adaptadores.salida.asistente_gemini import AsistenteGemini
from app.adaptadores.salida.asistente_reglas import AsistenteReglas
from app.adaptadores.salida.captcha_turnstile import CaptchaDesactivado, CaptchaTurnstile
from app.adaptadores.salida.repositorio_administracion_sql import RepositorioAdministracionSQL
from app.adaptadores.salida.pasarela_stripe import PasarelaFalsa, PasarelaStripe
from app.adaptadores.salida.repositorio_inmuebles_sql import RepositorioInmueblesSQL
from app.adaptadores.salida.repositorio_solicitudes_sql import (
    RepositorioPagosSQL, RepositorioReservasSQL, RepositorioSolicitudesSQL,
)
from app.adaptadores.salida.repositorio_usuarios_sql import RepositorioUsuariosSQL
from app.adaptadores.salida.seguridad import HasherBcrypt, ProveedorJWT
from app.dominio.usuario import Usuario
from app.puertos.almacen_fotos import AlmacenFotos
from app.puertos.asistente_ia import AsistenteIA
from app.puertos.captcha import VerificadorCaptcha
from app.puertos.administracion import RepositorioAdministracion
from app.puertos.pasarela import PasarelaPagos
from app.puertos.repositorios import (
    RepositorioInmuebles, RepositorioPagos, RepositorioReservas,
    RepositorioSolicitudes, RepositorioUsuarios,
)
from app.puertos.servicios import HasherContrasenas, ProveedorTokens

from .base_datos import FabricaSesiones
from .config import obtener_config

_bearer = HTTPBearer(auto_error=False)


def sesion_bd() -> Iterator[Session]:
    sesion = FabricaSesiones()
    try:
        yield sesion
    finally:
        sesion.close()


def repo_usuarios(s: Session = Depends(sesion_bd)) -> RepositorioUsuarios:
    return RepositorioUsuariosSQL(s)


def repo_inmuebles(s: Session = Depends(sesion_bd)) -> RepositorioInmuebles:
    return RepositorioInmueblesSQL(s)


def repo_solicitudes(s: Session = Depends(sesion_bd)) -> RepositorioSolicitudes:
    return RepositorioSolicitudesSQL(s)


def repo_reservas(s: Session = Depends(sesion_bd)) -> RepositorioReservas:
    return RepositorioReservasSQL(s)


def repo_pagos(s: Session = Depends(sesion_bd)) -> RepositorioPagos:
    return RepositorioPagosSQL(s)


def repo_admin(s: Session = Depends(sesion_bd)) -> RepositorioAdministracion:
    return RepositorioAdministracionSQL(s)


def hasher() -> HasherContrasenas:
    return HasherBcrypt()


def tokens() -> ProveedorTokens:
    c = obtener_config()
    return ProveedorJWT(c.jwt_secret, c.jwt_minutos)


def pasarela() -> PasarelaPagos:
    c = obtener_config()
    if c.stripe_secret_key:
        return PasarelaStripe(c.stripe_secret_key, c.stripe_webhook_secret, c.stripe_url_exito, c.stripe_url_cancelar)
    return PasarelaFalsa(c.url_publica)


@lru_cache
def asistente_ia() -> AsistenteIA:
    """Con clave usa Gemini (y reglas si Gemini falla); sin clave, solo reglas."""
    c = obtener_config()
    if c.gemini_api_key:
        return AsistenteGemini(c.gemini_api_key, c.gemini_modelo, respaldo=AsistenteReglas())
    return AsistenteReglas()


@lru_cache
def almacen_fotos() -> AlmacenFotos:
    """Supabase Storage si hay URL y clave; si no, la carpeta local media."""
    c = obtener_config()
    if c.supabase_url and c.supabase_secret_key:
        return AlmacenSupabase(c.supabase_url, c.supabase_secret_key, c.supabase_bucket)
    return AlmacenLocal(c.carpeta_media, c.url_publica)


@lru_cache
def captcha() -> VerificadorCaptcha:
    """Turnstile si hay las dos claves; si no, desactivado."""
    c = obtener_config()
    if c.turnstile_site_key and c.turnstile_secret_key:
        return CaptchaTurnstile(c.turnstile_secret_key, c.turnstile_site_key)
    return CaptchaDesactivado()


def usuario_actual(
    cred: HTTPAuthorizationCredentials | None = Depends(_bearer),
    repo: RepositorioUsuarios = Depends(repo_usuarios),
    proveedor: ProveedorTokens = Depends(tokens),
) -> Usuario:
    id_usuario = proveedor.leer(cred.credentials) if cred else None
    usuario = repo.buscar_por_id(id_usuario) if id_usuario else None
    if not usuario:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Tu sesión expiró. Inicia sesión de nuevo.")
    return usuario
