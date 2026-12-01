"""Backend con el captcha ACTIVO pero con Cloudflare simulado (este entorno no tiene salida a Cloudflare)."""
import uvicorn
from app.infraestructura.dependencias import captcha
from app.main import app
from app.puertos.captcha import VerificadorCaptcha


class CaptchaSimulado(VerificadorCaptcha):
    activo = True
    clave_sitio = "1x00000000000000000000AA"

    def verificar(self, token, ip=None):
        return token == "XXXX.DUMMY.TOKEN.XXXX"


app.dependency_overrides[captcha] = CaptchaSimulado
uvicorn.run(app, port=8000)
