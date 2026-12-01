"""Pruebas para "romper" UniArrienda: datos inválidos, abusos y peticiones simultáneas.

Cada escenario dice qué DEBERÍA pasar y compara con lo que pasa de verdad.
Un error 500 siempre es una falla: significa que el servidor no controló la situación.

Uso (backend corriendo, con los datos de generar_datos.py y la pasarela falsa):
    python -m pruebas_carga.romper --url http://localhost:8000 --etiqueta antes
Genera pruebas_carga/resultados/romper_<etiqueta>.md y .json
"""
import argparse
import json
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

import httpx

CLAVE = "clave1234"


class ClienteTolerante(httpx.Client):
    """Si el servidor corta la conexión, lo registra como respuesta 599 en vez de detener las pruebas."""

    def request(self, *args, **kwargs):
        for intento in range(2):  # tras un error 500 el servidor cierra la conexión: se reintenta una vez
            try:
                return super().request(*args, **kwargs)
            except httpx.TransportError as e:
                if intento:
                    return httpx.Response(599, text=f"conexión cortada por el servidor: {e}")


class Prueba:
    def __init__(self, url):
        self.http = ClienteTolerante(base_url=url, timeout=60)
        self.resultados = []

    def cab(self, tok):
        return {"Authorization": f"Bearer {tok}"} if tok else {}

    def login(self, correo):
        return self.http.post("/auth/login", json={"correo": correo, "contrasena": CLAVE}).json()["token"]

    def nuevo(self, rol):
        correo = f"romper.{rol}.{uuid.uuid4().hex[:10]}@uniarrienda.co"
        r = self.http.post("/auth/registro", json={
            "nombre": "Prueba Romper", "correo": correo, "contrasena": CLAVE, "telefono": "3001234567",
            "rol": rol, "universidad": "Universidad Nacional de Colombia" if rol == "estudiante" else None})
        return r.json()["token"]

    def inmueble(self, tok, **cambios):
        datos = {"titulo": "Habitación de prueba", "descripcion": "Prueba", "precio": 800000, "tipo": "habitacion",
                 "direccion": "Calle 45 # 13-20", "barrio": "Chapinero",
                 "fotografias": [{"url": "https://picsum.photos/seed/romper/800/600", "espacio": "habitacion"}]}
        datos.update(cambios)
        return self.http.post("/inmuebles", json=datos, headers=self.cab(tok))

    def registrar(self, categoria, escenario, esperado, obtenido, ok, detalle=""):
        self.resultados.append({"categoria": categoria, "escenario": escenario, "esperado": esperado,
                                "obtenido": obtenido, "ok": ok, "detalle": detalle[:200]})
        print(f"[{'OK ' if ok else 'FALLA'}] {escenario}: esperado {esperado}, obtenido {obtenido} {detalle[:120]}")

    def codigo(self, categoria, escenario, r, validos):
        self.registrar(categoria, escenario, " o ".join(map(str, validos)), r.status_code,
                       r.status_code in validos, "" if r.status_code in validos else r.text)


def simultaneo(n, funcion):
    with ThreadPoolExecutor(n) as ex:
        return list(ex.map(lambda _: funcion(), range(n)))


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--url", default="http://localhost:8000")
    p.add_argument("--etiqueta", default="prueba")
    a = p.parse_args()
    t = Prueba(a.url)
    arr, est, est2 = t.nuevo("arrendador"), t.nuevo("estudiante"), t.nuevo("estudiante")
    largo = lambda n: "x" * n  # noqa: E731

    # ---------------- 1. Datos inválidos ----------------
    C = "Datos inválidos"
    t.codigo(C, "Barrio de 300 caracteres (la columna admite 120)", t.inmueble(arr, barrio=largo(300)), [422])
    t.codigo(C, "Dirección de 500 caracteres (la columna admite 200)", t.inmueble(arr, direccion=largo(500)), [422])
    t.codigo(C, "URL de foto de 1000 caracteres (admite 500)",
             t.inmueble(arr, fotografias=[{"url": "https://x.co/" + largo(1000), "espacio": "sala"}]), [422])
    t.codigo(C, "Espacio de foto de 200 caracteres (admite 60)",
             t.inmueble(arr, fotografias=[{"url": "https://x.co/a.jpg", "espacio": largo(200)}]), [422])
    t.codigo(C, "Requisito de 1000 caracteres (admite 300)", t.inmueble(arr, requisitos=[largo(1000)]), [422])
    t.codigo(C, "Descripción de 2 MB", t.inmueble(arr, descripcion=largo(2_000_000)), [422])
    t.codigo(C, "500 fotos en un inmueble",
             t.inmueble(arr, fotografias=[{"url": f"https://x.co/{i}.jpg", "espacio": "sala"} for i in range(500)]), [422])
    t.codigo(C, "1000 requisitos en un inmueble", t.inmueble(arr, requisitos=["No fumar"] * 1000), [422])
    t.codigo(C, "Latitud 200 (fuera del planeta)", t.inmueble(arr, latitud=200, longitud=-74), [422])
    t.codigo(C, "Precio negativo", t.inmueble(arr, precio=-5), [422])
    t.codigo(C, "Precio absurdo (10 billones)", t.inmueble(arr, precio=10_000_000_000_000), [422])
    t.codigo(C, "Tipo de inmueble inventado", t.inmueble(arr, tipo="castillo"), [422])
    t.codigo(C, "Registro con universidad de 500 caracteres (admite 160)", t.http.post("/auth/registro", json={
        "nombre": "Prueba", "correo": f"u.{uuid.uuid4().hex[:8]}@x.co", "contrasena": CLAVE,
        "telefono": "3001234567", "rol": "estudiante", "universidad": largo(500)}), [422])
    t.codigo(C, "Perfil con nombre de 500 caracteres",
             t.http.put("/usuarios/yo", json={"nombre": largo(500)}, headers=t.cab(est)), [422])
    t.codigo(C, "Búsqueda con texto de 10.000 caracteres", t.http.get("/inmuebles", params={"texto": largo(10_000)}), [200, 422])
    t.codigo(C, "Búsqueda con comodines SQL (%_')", t.http.get("/inmuebles", params={"texto": "%_' OR 1=1 --"}), [200])
    t.codigo(C, "JSON mal formado", t.http.post("/inmuebles", content=b"{titulo:", headers={
        **t.cab(arr), "Content-Type": "application/json"}), [422])

    # ---------------- 2. Seguridad y permisos ----------------
    C = "Seguridad"
    t.codigo(C, "Token falso", t.http.get("/usuarios/yo", headers={"Authorization": "Bearer abc.def.ghi"}), [401])
    t.codigo(C, "Sin token en una ruta privada", t.http.get("/solicitudes/mias"), [401])
    t.codigo(C, "Estudiante entrando a rutas de administrador", t.http.get("/admin/usuarios", headers=t.cab(est)), [403])
    mio = t.inmueble(arr).json()["id_inmueble"]
    otro_arr = t.nuevo("arrendador")
    t.codigo(C, "Arrendador cambiando el inmueble de otro", t.http.patch(
        f"/inmuebles/{mio}/disponibilidad", json={"disponible": False}, headers=t.cab(otro_arr)), [403])
    t.codigo(C, "Inmueble que no existe", t.http.get("/inmuebles/99999999"), [404])
    t.codigo(C, "ID negativo", t.http.get("/inmuebles/-1"), [404, 422])

    # ---------------- 3. Peticiones simultáneas ----------------
    C = "Concurrencia"
    correo = f"doble.{uuid.uuid4().hex[:8]}@uniarrienda.co"
    rs = simultaneo(10, lambda: t.http.post("/auth/registro", json={
        "nombre": "Doble", "correo": correo, "contrasena": CLAVE, "telefono": "3001234567", "rol": "estudiante",
        "universidad": "Universidad de los Andes"}))
    cod = sorted(r.status_code for r in rs)
    t.registrar(C, "10 registros simultáneos con el mismo correo", "1×201 y 9×409", cod,
                cod.count(201) == 1 and all(c in (201, 409) for c in cod))

    inm = t.inmueble(arr).json()["id_inmueble"]
    rs = simultaneo(10, lambda: t.http.post("/solicitudes", json={"inmueble_id": inm}, headers=t.cab(est)))
    cod = sorted(r.status_code for r in rs)
    t.registrar(C, "10 solicitudes simultáneas del mismo estudiante al mismo inmueble", "1×201 y 9×409", cod,
                cod.count(201) == 1 and all(c in (201, 409) for c in cod))

    inm = t.inmueble(arr).json()["id_inmueble"]
    sol = t.http.post("/solicitudes", json={"inmueble_id": inm}, headers=t.cab(est)).json()["id_solicitud"]
    rs = simultaneo(5, lambda: t.http.post(f"/solicitudes/{sol}/aprobar", json={"fecha_inicio": "2027-01-15T00:00:00"},
                                           headers=t.cab(arr)))
    cod = sorted(r.status_code for r in rs)
    t.registrar(C, "Aprobar 5 veces a la vez la misma solicitud", "1×201 y el resto 400/409", cod,
                cod.count(201) == 1 and all(c in (201, 400, 409) for c in cod))

    # ---------------- 4. Reglas de negocio ----------------
    C = "Reglas de negocio"
    inm = t.inmueble(arr).json()["id_inmueble"]
    s1 = t.http.post("/solicitudes", json={"inmueble_id": inm}, headers=t.cab(est)).json()["id_solicitud"]
    s2 = t.http.post("/solicitudes", json={"inmueble_id": inm}, headers=t.cab(est2)).json()["id_solicitud"]
    fecha = {"fecha_inicio": "2027-01-15T00:00:00"}
    t.http.post(f"/solicitudes/{s1}/aprobar", json=fecha, headers=t.cab(arr))
    r = t.http.post(f"/solicitudes/{s2}/aprobar", json=fecha, headers=t.cab(arr))
    t.codigo(C, "Aprobar una segunda solicitud del mismo inmueble (doble reserva)", r, [400, 409])

    inm = t.inmueble(arr).json()["id_inmueble"]
    s = t.http.post("/solicitudes", json={"inmueble_id": inm}, headers=t.cab(est)).json()["id_solicitud"]
    res = t.http.post(f"/solicitudes/{s}/aprobar", json=fecha, headers=t.cab(arr)).json()["id_reserva"]
    url = t.http.post(f"/reservas/{res}/iniciar-pago", headers=t.cab(arr)).json().get("url_pago", "")
    if "/pagos/falso/" in url:
        t.http.get("/" + url.split("://", 1)[-1].split("/", 1)[1])
        t.codigo(C, "Cancelar una reserva ya pagada", t.http.post(f"/reservas/{res}/cancelar", headers=t.cab(est)), [400])
        t.codigo(C, "Iniciar otra vez un pago ya aprobado",
                 t.http.post(f"/reservas/{res}/iniciar-pago", headers=t.cab(arr)), [400])
    t.codigo(C, "Solicitar el propio inmueble (arrendador)",
             t.http.post("/solicitudes", json={"inmueble_id": inm}, headers=t.cab(arr)), [403])

    # ---------------- 5. Volumen ----------------
    C = "Volumen"
    r = t.http.get("/inmuebles")
    t.registrar(C, "Búsqueda sin filtros devuelve una página, no toda la base", "≤ 100 filas", len(r.json()),
                len(r.json()) <= 100, f"X-Total-Count={r.headers.get('X-Total-Count')}")
    t.codigo(C, "Pedir 100.000 resultados de una vez", t.http.get("/inmuebles", params={"limite": 100000}), [422])
    t.codigo(C, "Página negativa", t.http.get("/inmuebles", params={"desplazamiento": -1}), [422])

    ok = sum(x["ok"] for x in t.resultados)
    print(f"\n{ok}/{len(t.resultados)} escenarios correctos")
    salida = Path("pruebas_carga/resultados")
    salida.mkdir(parents=True, exist_ok=True)
    datos = {"fecha": datetime.now().isoformat(timespec="seconds"), "etiqueta": a.etiqueta,
             "correctos": ok, "total": len(t.resultados), "resultados": t.resultados}
    (salida / f"romper_{a.etiqueta}.json").write_text(json.dumps(datos, ensure_ascii=False, indent=2), encoding="utf-8")
    md = [f"# Pruebas para romper la app «{a.etiqueta}» · {datos['fecha']}", "",
          f"**{ok} de {len(t.resultados)} escenarios correctos.**", "",
          "| Categoría | Escenario | Esperado | Obtenido | Resultado |", "| --- | --- | --- | --- | --- |"]
    md += [f"| {x['categoria']} | {x['escenario']} | {x['esperado']} | {x['obtenido']} | {'OK' if x['ok'] else 'FALLA'} |"
           for x in t.resultados]
    (salida / f"romper_{a.etiqueta}.md").write_text("\n".join(md) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
