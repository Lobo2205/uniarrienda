"""Caso de uso: exigir el captcha antes de iniciar sesión o registrarse."""
from typing import Optional

from app.dominio.errores import ErrorDominio
from app.puertos.captcha import VerificadorCaptcha


class ExigirCaptcha:
    def __init__(self, verificador: VerificadorCaptcha):
        self.verificador = verificador

    def ejecutar(self, token: Optional[str], ip: Optional[str] = None) -> None:
        if self.verificador.activo and not self.verificador.verificar(token, ip):
            raise ErrorDominio("Confirma que no eres un robot: completa el captcha e intenta de nuevo.")
