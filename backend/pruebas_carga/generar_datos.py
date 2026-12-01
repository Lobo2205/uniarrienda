"""Generador de datos masivos para UniArrienda (~2000 registros).

Crea los datos A TRAVÉS DE LA API, igual que lo haría la app: así se prueba todo el
camino (rutas → casos de uso → dominio → repositorios → PostgreSQL), no solo la base.

Registros que crea (por defecto):
    500 usuarios      (400 estudiantes + 100 arrendadores)
    600 inmuebles     (algunos no disponibles y algunos suspendidos por el admin)
    700 solicitudes   (pendientes, aprobadas, rechazadas y canceladas)
    100 reservas      (activas, confirmadas y canceladas)
    100 pagos         (sin iniciar, pendientes, aprobados y rechazados)
    = 2000 registros

Además crea dos usuarios "pesados" para estresar las listas por usuario:
    carga.arrendador.grande@uniarrienda.co  → 60 inmuebles y ~200 solicitudes recibidas
    carga.estudiante.grande@uniarrienda.co  → 60 solicitudes enviadas

Uso (con el backend corriendo y SIN clave de Stripe, para usar la pasarela falsa):
    python -m pruebas_carga.generar_datos --url http://localhost:8000
Contraseña de todos los usuarios generados: clave1234
"""
import argparse
import json
import random
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta
from pathlib import Path

import httpx
from faker import Faker

CLAVE = "clave1234"
BARRIOS = [
    ("Chapinero", 4.6486, -74.0628), ("Chapinero Alto", 4.6440, -74.0560), ("Teusaquillo", 4.6370, -74.0780),
    ("La Candelaria", 4.5970, -74.0730), ("Las Aguas", 4.6020, -74.0670), ("Galerías", 4.6460, -74.0750),
    ("Palermo", 4.6400, -74.0710), ("Usaquén", 4.6950, -74.0310), ("Cedritos", 4.7230, -74.0400),
    ("Salitre", 4.6510, -74.1000), ("Modelia", 4.6720, -74.1160), ("Suba", 4.7400, -74.0840),
    ("Kennedy", 4.6280, -74.1460), ("La Soledad", 4.6330, -74.0740), ("Quinta Camacho", 4.6550, -74.0580),
]
UNIVERSIDADES = [
    "Universidad Nacional de Colombia", "Universidad de los Andes", "Pontificia Universidad Javeriana",
    "Universidad del Rosario", "Universidad Externado", "Universidad Distrital", "Universidad de La Sabana",
    "Universidad Pedagógica Nacional", "Universidad Santo Tomás", "Universidad Piloto",
]
TIPOS = ["habitacion", "habitacion", "apartaestudio", "apartamento", "casa"]
NOMBRE_TIPO = {"habitacion": "Habitación", "apartaestudio": "Apartaestudio", "apartamento": "Apartamento",
               "casa": "Casa"}
ESPACIOS = ["habitacion", "sala", "cocina", "bano", "fachada"]
REQUISITOS = ["Carta laboral o del acudiente", "Depósito de un mes", "Contrato mínimo de 6 meses",
              "No fumar dentro del inmueble", "Fiador o codeudor", "Copia del carné estudiantil"]

fake = Faker("es_CO")
Faker.seed(2205)
random.seed(2205)


class Cliente:
    """Cliente HTTP mínimo con reintentos y conteo de errores."""

    def __init__(self, url: str):
        self.http = httpx.Client(base_url=url, timeout=60)
        self.errores: list[str] = []
        self.peticiones = 0

    def llamar(self, metodo, ruta, token=None, **kw):
        self.peticiones += 1
        cabeceras = {"Authorization": f"Bearer {token}"} if token else {}
        r = self.http.request(metodo, ruta, headers=cabeceras, **kw)
        if r.status_code >= 400:
            self.errores.append(f"{metodo} {ruta} → {r.status_code}: {r.text[:160]}")
        return r


def registrar(c: Cliente, i: int, rol: str, correo: str | None = None) -> dict:
    nombre = fake.name()
    correo = correo or f"carga.{rol}.{i}@uniarrienda.co"
    datos = {"nombre": nombre, "correo": correo, "contrasena": CLAVE,
             "telefono": f"3{random.randint(100000000, 299999999)}", "rol": rol,
             "universidad": random.choice(UNIVERSIDADES) if rol == "estudiante" else None}
    r = c.llamar("POST", "/auth/registro", json=datos)
    if r.status_code == 409:  # ya existía (corrida anterior): iniciar sesión
        r = c.llamar("POST", "/auth/login", json={"correo": correo, "contrasena": CLAVE})
    j = r.json()
    return {"token": j["token"], "id": j["usuario"]["id_usuario"], "nombre": nombre}


def inmueble_falso(i: int) -> dict:
    tipo = random.choice(TIPOS)
    barrio, lat, lng = random.choice(BARRIOS)
    base = {"habitacion": 650_000, "apartaestudio": 1_100_000, "apartamento": 1_800_000, "casa": 2_400_000}[tipo]
    precio = int(base * random.uniform(0.7, 1.5) / 10_000) * 10_000
    return {
        "titulo": f"{NOMBRE_TIPO[tipo]} en {barrio} #{i}",
        "descripcion": fake.paragraph(nb_sentences=3),
        "precio": precio, "tipo": tipo,
        "direccion": f"Calle {random.randint(1, 170)} # {random.randint(1, 120)}-{random.randint(1, 99)}",
        "barrio": barrio,
        "latitud": round(lat + random.uniform(-0.006, 0.006), 6),
        "longitud": round(lng + random.uniform(-0.006, 0.006), 6),
        "especificaciones": {
            "habitaciones": random.randint(1, 4), "banos": random.randint(1, 3),
            "cocina": random.random() < 0.7, "estacionamiento": random.random() < 0.3,
            "mascotas": random.random() < 0.4, "wifi": random.random() < 0.8,
            "servicios_incluidos": random.random() < 0.6,
        },
        "fotografias": [{"url": f"https://picsum.photos/seed/ua{i}{k}/800/600", "espacio": e}
                        for k, e in enumerate(random.sample(ESPACIOS, random.randint(1, 3)))],
        "requisitos": random.sample(REQUISITOS, random.randint(0, 3)),
    }


def paralelo(funcion, elementos, hilos):
    with ThreadPoolExecutor(hilos) as ex:
        return list(ex.map(funcion, elementos))


def main():
    p = argparse.ArgumentParser(description="Genera ~2000 registros en UniArrienda a través de la API")
    p.add_argument("--url", default="http://localhost:8000")
    p.add_argument("--estudiantes", type=int, default=400)
    p.add_argument("--arrendadores", type=int, default=100)
    p.add_argument("--inmuebles", type=int, default=600)
    p.add_argument("--solicitudes", type=int, default=710)
    p.add_argument("--reservas", type=int, default=100)
    p.add_argument("--hilos", type=int, default=12)
    p.add_argument("--salida", default="pruebas_carga/resultados/generacion.json")
    a = p.parse_args()
    c = Cliente(a.url)
    t0 = time.perf_counter()
    conteo = {}

    print("1/6 Usuarios…")
    admin = c.llamar("POST", "/auth/login", json={"correo": "angel@uniarrienda.co", "contrasena": CLAVE}).json()["token"]
    estudiantes = paralelo(lambda i: registrar(c, i, "estudiante"), range(a.estudiantes - 1), a.hilos)
    arrendadores = paralelo(lambda i: registrar(c, i, "arrendador"), range(a.arrendadores - 1), a.hilos)
    est_grande = registrar(c, 0, "estudiante", "carga.estudiante.grande@uniarrienda.co")
    arr_grande = registrar(c, 0, "arrendador", "carga.arrendador.grande@uniarrienda.co")
    estudiantes.append(est_grande)
    arrendadores.append(arr_grande)
    conteo["usuarios"] = len(estudiantes) + len(arrendadores)

    print("2/6 Inmuebles…")
    duenos = [arr_grande] * 60 + [random.choice(arrendadores) for _ in range(a.inmuebles - 60)]

    def publicar(par):
        i, dueno = par
        r = c.llamar("POST", "/inmuebles", dueno["token"], json=inmueble_falso(i))
        return {"id": r.json()["id_inmueble"], "dueno": dueno} if r.status_code == 201 else None

    inmuebles = [x for x in paralelo(publicar, list(enumerate(duenos)), a.hilos) if x]
    conteo["inmuebles"] = len(inmuebles)

    print("3/6 Solicitudes…")
    # Cada estudiante pide inmuebles distintos; el arrendador grande recibe muchas.
    de_grande = [x for x in inmuebles if x["dueno"] is arr_grande]
    pares, usados = [], set()
    for k in range(a.solicitudes):
        est = est_grande if k < 60 else random.choice(estudiantes)
        inm = random.choice(de_grande) if k % 3 == 0 else random.choice(inmuebles)
        if (est["id"], inm["id"]) in usados:
            continue
        usados.add((est["id"], inm["id"]))
        pares.append((est, inm))

    def solicitar(par):
        est, inm = par
        r = c.llamar("POST", "/solicitudes", est["token"], json={"inmueble_id": inm["id"]})
        return {"id": r.json()["id_solicitud"], "est": est, "inm": inm} if r.status_code == 201 else None

    solicitudes = [x for x in paralelo(solicitar, pares, a.hilos) if x]
    conteo["solicitudes"] = len(solicitudes)

    print("4/6 Aprobar, rechazar y cancelar…")
    random.shuffle(solicitudes)
    # Una aprobación por inmueble (aprobar dos del mismo inmueble es justo lo que no debe pasar)
    aprobadas, vistos = [], set()
    for s in solicitudes:
        if len(aprobadas) == a.reservas:
            break
        if s["inm"]["id"] not in vistos:
            vistos.add(s["inm"]["id"])
            aprobadas.append(s)
    resto = [s for s in solicitudes if s not in aprobadas]
    rechazadas, canceladas = resto[:120], resto[120:200]
    inicio = (datetime.now() + timedelta(days=15)).strftime("%Y-%m-%dT00:00:00")

    def aprobar(s):
        r = c.llamar("POST", f"/solicitudes/{s['id']}/aprobar", s["inm"]["dueno"]["token"], json={"fecha_inicio": inicio})
        return {**s, "reserva": r.json()["id_reserva"]} if r.status_code == 201 else None

    reservas = [x for x in paralelo(aprobar, aprobadas, a.hilos) if x]
    paralelo(lambda s: c.llamar("POST", f"/solicitudes/{s['id']}/rechazar", s["inm"]["dueno"]["token"]), rechazadas, a.hilos)
    paralelo(lambda s: c.llamar("POST", f"/solicitudes/{s['id']}/cancelar", s["est"]["token"]), canceladas, a.hilos)
    conteo["reservas"] = len(reservas)
    conteo["pagos"] = len(reservas)  # cada reserva nace con su pago en "sin_iniciar"

    print("5/6 Pagos en todos los estados…")
    # 40 aprobados, 25 pendientes, 10 rechazados, 15 sin iniciar, 10 reservas canceladas
    aprob, pend, rech, cancel = reservas[:40], reservas[40:65], reservas[65:75], reservas[90:100]
    falsa = True

    def iniciar(s):
        r = c.llamar("POST", f"/reservas/{s['reserva']}/iniciar-pago", s["inm"]["dueno"]["token"])
        return r.json().get("url_pago", "") if r.status_code == 200 else ""

    def pagar(s, aprobado=True):
        url = iniciar(s)
        if "/pagos/falso/" not in url:
            return False
        ruta = url.split("://", 1)[-1].split("/", 1)[1]
        c.llamar("GET", "/" + ruta + ("" if aprobado else "&aprobado=false"))
        return True

    resultados = paralelo(pagar, aprob, a.hilos)
    if not all(resultados):
        falsa = False
        print("   AVISO: el backend usa Stripe real; los pagos quedan pendientes (quita STRIPE_SECRET_KEY para cargar todos los estados).")
    paralelo(iniciar, pend, a.hilos)
    paralelo(lambda s: pagar(s, aprobado=False), rech, a.hilos)
    paralelo(lambda s: c.llamar("POST", f"/reservas/{s['reserva']}/cancelar", s["inm"]["dueno"]["token"]), cancel, a.hilos)

    print("6/6 Inmuebles no disponibles y suspendidos…")
    ocupados = {s["inm"]["id"] for s in reservas}
    libres = [x for x in inmuebles if x["id"] not in ocupados]
    random.shuffle(libres)
    paralelo(lambda x: c.llamar("PATCH", f"/inmuebles/{x['id']}/disponibilidad", x["dueno"]["token"],
                                json={"disponible": False}), libres[:30], a.hilos)
    paralelo(lambda x: c.llamar("PATCH", f"/admin/inmuebles/{x['id']}/suspension", admin,
                                json={"suspendido": True}), libres[30:40], a.hilos)

    total = sum(conteo.values())
    segundos = round(time.perf_counter() - t0, 1)
    resumen = {"fecha": datetime.now().isoformat(timespec="seconds"), "url": a.url, "registros": conteo,
               "total_registros": total, "segundos": segundos, "peticiones_http": c.peticiones,
               "pasarela_falsa": falsa, "errores": len(c.errores), "detalle_errores": c.errores[:50]}
    Path(a.salida).parent.mkdir(parents=True, exist_ok=True)
    Path(a.salida).write_text(json.dumps(resumen, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"\nListo: {total} registros {conteo} en {segundos} s, {c.peticiones} peticiones, {len(c.errores)} errores.")
    for e in c.errores[:10]:
        print("   ", e)
    print(f"Resumen guardado en {a.salida}")


if __name__ == "__main__":
    main()
