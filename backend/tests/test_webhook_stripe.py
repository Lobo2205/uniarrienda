"""El webhook de Stripe aprueba el pago aunque se haya pagado una sesión que ya no es la última."""
import hashlib
import hmac
import json
import time

from app.adaptadores.salida.pasarela_stripe import PasarelaStripe
from app.aplicacion.pagos import ProcesarEventoPago
from app.dominio.solicitud import EstadoPago

SECRETO = "whsec_prueba"


def evento_firmado(tipo, id_sesion, id_reserva, pagado=True):
    cuerpo = json.dumps({
        "id": "evt_1", "object": "event", "type": tipo,
        "data": {"object": {"id": id_sesion, "object": "checkout.session",
                            "payment_status": "paid" if pagado else "unpaid",
                            "metadata": {"id_reserva": str(id_reserva), "id_pago": "1"}}},
    }).encode()
    t = int(time.time())
    firma = hmac.new(SECRETO.encode(), f"{t}.".encode() + cuerpo, hashlib.sha256).hexdigest()
    return cuerpo, f"t={t},v1={firma}"


class _Pago:
    def __init__(self):
        self.reserva_id, self.referencia, self.estado = 7, "cs_nueva", EstadoPago.PENDIENTE

    def actualizar_estado(self, e):
        self.estado = e


class _RepoPagos:
    def __init__(self, pago):
        self.pago = pago

    def buscar_por_referencia(self, ref):
        return self.pago if ref == self.pago.referencia else None

    def buscar_por_reserva(self, id_reserva):
        return self.pago if id_reserva == self.pago.reserva_id else None

    def guardar(self, p):
        return p


class _Vacio:
    def buscar_por_id(self, _):
        return None


def test_pago_de_sesion_anterior_se_aprueba():
    pasarela = PasarelaStripe("sk_test_x", SECRETO, "http://x/ok", "http://x/no")
    pago = _Pago()
    caso = ProcesarEventoPago(_RepoPagos(pago), _Vacio(), _Vacio(), pasarela)

    # Firma incorrecta: se ignora
    cuerpo, _ = evento_firmado("checkout.session.completed", "cs_vieja", 7)
    caso.ejecutar(cuerpo, "t=1,v1=malo")
    assert pago.estado == EstadoPago.PENDIENTE

    # Vencimiento de la sesión vieja: no toca el intento actual
    cuerpo, firma = evento_firmado("checkout.session.expired", "cs_vieja", 7, pagado=False)
    caso.ejecutar(cuerpo, firma)
    assert pago.estado == EstadoPago.PENDIENTE

    # Pago aprobado de la sesión vieja: se encuentra por la reserva y se aprueba
    cuerpo, firma = evento_firmado("checkout.session.completed", "cs_vieja", 7)
    caso.ejecutar(cuerpo, firma)
    assert pago.estado == EstadoPago.APROBADO


def test_crear_sesion_envia_el_monto_en_centavos(monkeypatch):
    """Stripe trata el COP como moneda de dos decimales: 850.000 pesos = 85.000.000 centavos."""
    from types import SimpleNamespace
    pasarela = PasarelaStripe("sk_test_x", SECRETO, "http://x/ok", "http://x/no")
    enviado = {}

    def crear(**kwargs):
        enviado.update(kwargs)
        return SimpleNamespace(id="cs_test_1", url="https://checkout.stripe.com/x")

    monkeypatch.setattr(pasarela._stripe.checkout.Session, "create", crear)
    pasarela.crear_sesion(850000, "cop", "Arriendo", {"id_pago": 1})
    assert enviado["line_items"][0]["price_data"]["unit_amount"] == 85_000_000
