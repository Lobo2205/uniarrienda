"""Pruebas del captcha (Turnstile simulado: no se sale a internet)."""
import httpx
from fastapi.testclient import TestClient

from app.adaptadores.salida.captcha_turnstile import CaptchaDesactivado, CaptchaTurnstile
from app.infraestructura.dependencias import captcha
from app.main import app

cliente = TestClient(app)
VALIDO = "XXXX.DUMMY.TOKEN.XXXX"


def _turnstile(responde=None):
    """Cloudflare simulado: success=True solo para el token VALIDO (o falla con un código HTTP)."""
    recibidos = []

    def manejar(peticion: httpx.Request):
        recibidos.append(dict(x.split("=", 1) for x in peticion.content.decode().split("&")))
        if responde:
            return httpx.Response(responde)
        return httpx.Response(200, json={"success": recibidos[-1]["response"] == VALIDO})

    return CaptchaTurnstile("secreta", "1x00000000000000000000AA",
                            cliente=httpx.Client(transport=httpx.MockTransport(manejar))), recibidos


def test_adaptador_turnstile():
    v, recibidos = _turnstile()
    assert v.verificar(VALIDO, "1.2.3.4") is True
    assert recibidos[0] == {"secret": "secreta", "response": VALIDO, "remoteip": "1.2.3.4"}
    assert v.verificar("token-falso") is False
    assert v.verificar(None) is False and len(recibidos) == 2  # sin token ni se consulta
    caido, _ = _turnstile(responde=503)
    assert caido.verificar(VALIDO) is False  # si Cloudflare no responde, no se deja pasar
    assert CaptchaDesactivado().verificar(None) is True


def test_login_y_registro_exigen_captcha_cuando_esta_activo():
    assert cliente.get("/captcha/config").json() == {"activo": False, "clave_sitio": None}
    v, _ = _turnstile()
    app.dependency_overrides[captcha] = lambda: v
    try:
        assert cliente.get("/captcha/config").json() == {"activo": True, "clave_sitio": "1x00000000000000000000AA"}
        nuevo = {"nombre": "Robot", "correo": "cap@test.co", "contrasena": "clave1234", "telefono": "3001234567",
                 "rol": "arrendador"}
        r = cliente.post("/auth/registro", json=nuevo)
        assert r.status_code == 400 and "robot" in r.json()["detail"]
        assert cliente.post("/auth/registro", json=nuevo | {"captcha_token": "falso"}).status_code == 400
        assert cliente.post("/auth/registro", json=nuevo | {"captcha_token": VALIDO}).status_code == 201

        login = {"correo": "cap@test.co", "contrasena": "clave1234"}
        assert cliente.post("/auth/login", json=login).status_code == 400
        assert cliente.post("/auth/login", json=login | {"captcha_token": VALIDO}).status_code == 200
        assert cliente.post("/auth/login", json=login | {"captcha_token": "x" * 2049}).status_code == 422
    finally:
        app.dependency_overrides.clear()
    # Apagado (sin claves): se entra sin token, como en las demás pruebas
    assert cliente.post("/auth/login", json={"correo": "cap@test.co", "contrasena": "clave1234"}).status_code == 200
