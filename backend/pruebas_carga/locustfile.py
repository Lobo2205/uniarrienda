"""Prueba de estrés con Locust: muchos usuarios usando UniArrienda al mismo tiempo.

Simula tres tipos de usuario con el peso de su uso real:
  - Estudiantes (70 %): buscan, filtran, ven detalles y revisan sus solicitudes.
  - Arrendadores (25 %): revisan sus inmuebles y las solicitudes recibidas.
  - Administradores (5 %): miran el resumen y las listas.

Usa los usuarios creados por generar_datos.py (contraseña clave1234).

Con interfaz web (abre http://localhost:8089):
    locust -f pruebas_carga/locustfile.py --host http://localhost:8000
Sin interfaz, 100 usuarios durante 1 minuto, guardando CSV y reporte HTML:
    locust -f pruebas_carga/locustfile.py --host http://localhost:8000 --headless -u 100 -r 20 -t 1m \
        --csv pruebas_carga/resultados/locust --html pruebas_carga/resultados/locust.html
"""
import random

from locust import HttpUser, between, task

CLAVE = "clave1234"
BARRIOS = ["Chapinero", "Teusaquillo", "La Candelaria", "Galerías", "Usaquén", "Cedritos", "Palermo"]


class _ConSesion(HttpUser):
    abstract = True
    correo = ""

    def on_start(self):
        r = self.client.post("/auth/login", json={"correo": self.elegir_correo(), "contrasena": CLAVE},
                             name="/auth/login")
        self.cab = {"Authorization": f"Bearer {r.json()['token']}"} if r.status_code == 200 else {}

    def elegir_correo(self):
        return self.correo


class Estudiante(_ConSesion):
    weight = 70
    wait_time = between(1, 3)

    def elegir_correo(self):
        return f"carga.estudiante.{random.randint(0, 398)}@uniarrienda.co"

    @task(5)
    def buscar(self):
        self.client.get("/inmuebles", name="/inmuebles (sin filtros)")

    @task(4)
    def buscar_con_filtros(self):
        r = self.client.get(f"/inmuebles?barrio={random.choice(BARRIOS)}&precio_max={random.choice([800000, 1200000, 2000000])}",
                            name="/inmuebles (filtros)")
        if r.status_code == 200 and r.json():
            i = random.choice(r.json())
            self.client.get(f"/inmuebles/{i['id_inmueble']}", name="/inmuebles/{id}")

    @task(2)
    def mis_solicitudes(self):
        self.client.get("/solicitudes/mias", headers=self.cab, name="/solicitudes/mias")


class Arrendador(_ConSesion):
    weight = 25
    wait_time = between(2, 5)

    def elegir_correo(self):
        # Uno de cada cinco es el arrendador grande (60 inmuebles y ~200 solicitudes)
        if random.random() < 0.2:
            return "carga.arrendador.grande@uniarrienda.co"
        return f"carga.arrendador.{random.randint(0, 98)}@uniarrienda.co"

    @task(3)
    def solicitudes_recibidas(self):
        self.client.get("/solicitudes/recibidas", headers=self.cab, name="/solicitudes/recibidas")

    @task(2)
    def mis_inmuebles(self):
        self.client.get("/inmuebles/mios", headers=self.cab, name="/inmuebles/mios")


class Administrador(_ConSesion):
    weight = 5
    wait_time = between(3, 6)
    correo = "angel@uniarrienda.co"

    @task(3)
    def resumen(self):
        self.client.get("/admin/estadisticas", headers=self.cab, name="/admin/estadisticas")

    @task(2)
    def listas(self):
        ruta = random.choice(["/admin/usuarios", "/admin/inmuebles", "/admin/solicitudes", "/admin/pagos"])
        self.client.get(ruta, headers=self.cab, name=ruta)
