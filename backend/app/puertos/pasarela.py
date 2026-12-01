"""Puerto para la pasarela de pagos. El negocio no sabe que por detrás es Stripe."""
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import Optional


@dataclass
class SesionPago:
    """Lo que la pasarela necesita devolver para que el estudiante pague."""
    referencia: str   # id de la sesión en la pasarela
    url_pago: str     # URL donde el estudiante completa el pago


@dataclass
class ResultadoWebhook:
    """Lo que el webhook de la pasarela nos informa cuando el estudiante termina."""
    referencia: str
    aprobado: bool
    # Reserva a la que pertenece la sesión (viaja en la metadata). Sirve cuando el arrendador
    # inició el pago varias veces y el estudiante pagó una sesión que ya no es la última.
    id_reserva: Optional[int] = None


class PasarelaPagos(ABC):
    @abstractmethod
    def crear_sesion(self, monto: int, moneda: str, descripcion: str, metadata: dict) -> SesionPago: ...

    @abstractmethod
    def obtener_url(self, referencia: str) -> Optional[str]:
        """URL de pago de una sesión ya creada (para que el estudiante pague desde su app)."""

    @abstractmethod
    def leer_evento(self, cuerpo: bytes, firma: str) -> Optional[ResultadoWebhook]:
        """Verifica la firma del webhook y devuelve el resultado, o None si no nos interesa."""
