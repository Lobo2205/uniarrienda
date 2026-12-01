"""Puerto del captcha: comprobar que quien inicia sesión o se registra es una persona y no un robot."""
from abc import ABC, abstractmethod
from typing import Optional


class VerificadorCaptcha(ABC):
    @property
    @abstractmethod
    def activo(self) -> bool:
        """False cuando no hay claves configuradas (desarrollo y pruebas de carga)."""

    @property
    @abstractmethod
    def clave_sitio(self) -> Optional[str]:
        """Clave pública que necesitan la web y la app para dibujar el captcha."""

    @abstractmethod
    def verificar(self, token: Optional[str], ip: Optional[str] = None) -> bool:
        """True si el token que generó el captcha en el navegador es válido."""
