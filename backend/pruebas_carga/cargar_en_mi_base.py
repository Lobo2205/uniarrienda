"""Carga los ~2.000 registros de prueba en TU base de datos (la del .env) con un solo comando.

Uso, desde la carpeta backend con el entorno activado:
    python -m pruebas_carga.cargar_en_mi_base

Qué hace:
  1. Arranca un backend temporal en el puerto 8001 con tu misma base de datos, pero con el captcha
     y Stripe apagados SOLO para esta carga (el generador crea las cuentas por la API y no puede
     resolver un captcha; los pagos se aprueban con la pasarela de prueba).
  2. Crea los datos por la API, como lo haría la gente: 400 estudiantes, 100 arrendadores,
     600 inmuebles, 710 solicitudes, 100 reservas con su pago.
  3. Apaga ese backend temporal. Tu backend normal (puerto 8000) y tu .env no se tocan.

Si ya se cargaron antes, no los duplica.
"""
import os
import subprocess
import sys
import time

import httpx

PUERTO = 8001
URL = f"http://localhost:{PUERTO}"
CLAVE = "clave1234"


def esperar_backend(segundos: int = 60) -> None:
    for _ in range(segundos * 2):
        try:
            if httpx.get(f"{URL}/captcha/config", timeout=2).status_code == 200:
                return
        except httpx.HTTPError:
            pass
        time.sleep(0.5)
    raise SystemExit("El backend temporal no arrancó. ¿Está encendido PostgreSQL?")


def revisar_requisitos() -> None:
    try:
        import faker  # noqa: F401
    except ImportError:
        raise SystemExit("Falta instalar las librerías de las pruebas. Corre primero:\n"
                         "    .venv\\Scripts\\pip install -r requirements-pruebas.txt")
    try:
        httpx.get(f"{URL}/captcha/config", timeout=2)
        raise SystemExit(f"El puerto {PUERTO} ya está ocupado (quizá quedó un backend de un intento anterior). "
                         "Ciérralo o reinicia el PC y vuelve a intentar.")
    except httpx.HTTPError:
        pass  # libre


def main() -> None:
    revisar_requisitos()
    # Variables vacías: tienen prioridad sobre el .env, así que apagan captcha, Stripe y Gemini en este proceso.
    entorno = dict(os.environ, TURNSTILE_SITE_KEY="", TURNSTILE_SECRET_KEY="", STRIPE_SECRET_KEY="",
                   STRIPE_WEBHOOK_SECRET="", GEMINI_API_KEY="")
    print(f"1/3 Arrancando un backend temporal en el puerto {PUERTO} con tu base de datos del .env...")
    servidor = subprocess.Popen([sys.executable, "-m", "uvicorn", "app.main:app", "--port", str(PUERTO),
                                 "--log-level", "warning"], env=entorno)
    try:
        esperar_backend()
        ya = httpx.post(f"{URL}/auth/login", json={"correo": "carga.estudiante.grande@uniarrienda.co",
                                                    "contrasena": CLAVE}, timeout=30)
        if ya.status_code == 200:
            print("Los datos de prueba YA están en tu base de datos. No se cargan de nuevo.")
            return
        admin = httpx.post(f"{URL}/auth/login", json={"correo": "angel@uniarrienda.co", "contrasena": CLAVE},
                           timeout=30)
        if admin.status_code != 200:
            raise SystemExit("No existe el administrador angel@uniarrienda.co con clave1234. "
                             "Corre primero: python -m app.infraestructura.semilla")
        print("2/3 Creando los registros por la API (tarda unos minutos)...")
        subprocess.run([sys.executable, "-m", "pruebas_carga.generar_datos", "--url", URL,
                        "--salida", "pruebas_carga/resultados/generacion_mi_base.json"], check=True, env=entorno)
        print("3/3 Listo. Los datos quedaron en tu base. Resumen: pruebas_carga/resultados/generacion_mi_base.json")
    finally:
        servidor.terminate()
        try:
            servidor.wait(timeout=20)
        except subprocess.TimeoutExpired:
            servidor.kill()


if __name__ == "__main__":
    main()
