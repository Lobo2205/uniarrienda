"""Adaptadores de salida del captcha.

- CaptchaTurnstile: Cloudflare Turnstile (gratis). El navegador resuelve el reto y entrega un token;
  el backend lo confirma con la API siteverify de Cloudflare usando la clave secreta.
- CaptchaDesactivado: cuando no hay claves en el .env (desarrollo, pruebas automáticas y de carga).
"""
import logging
from typing import Optional

import httpx

from app.puertos.captcha import VerificadorCaptcha

log = logging.getLogger("uniarrienda.captcha")
URL_VERIFICAR = "https://challenges.cloudflare.com/turnstile/v0/siteverify"


class CaptchaTurnstile(VerificadorCaptcha):
    def __init__(self, clave_secreta: str, clave_sitio: str, cliente: Optional[httpx.Client] = None):
        self._secreta, self._sitio = clave_secreta, clave_sitio
        self.cliente = cliente or httpx.Client()

    @property
    def activo(self) -> bool:
        return True

    @property
    def clave_sitio(self) -> Optional[str]:
        return self._sitio

    def verificar(self, token: Optional[str], ip: Optional[str] = None) -> bool:
        if not token:
            return False
        datos = {"secret": self._secreta, "response": token}
        if ip:
            datos["remoteip"] = ip
        try:
            r = self.cliente.post(URL_VERIFICAR, data=datos, timeout=8)
            r.raise_for_status()
            return r.json().get("success") is True
        except Exception as error:  # sin conexión con Cloudflare: por seguridad no se deja pasar
            log.warning("No se pudo verificar el captcha (%s)", type(error).__name__)
            return False


class CaptchaDesactivado(VerificadorCaptcha):
    @property
    def activo(self) -> bool:
        return False

    @property
    def clave_sitio(self) -> Optional[str]:
        return None

    def verificar(self, token: Optional[str], ip: Optional[str] = None) -> bool:
        return True
