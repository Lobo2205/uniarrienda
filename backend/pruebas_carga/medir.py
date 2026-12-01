"""Mide el tiempo de respuesta de los endpoints principales con la base llena.

Por cada endpoint hace N peticiones seguidas y reporta:
  mediana y p95 (ms), filas devueltas, tamaño de la respuesta (KB)
  y consultas SQL por petición (si el backend corre con CONTAR_CONSULTAS=1).

Uso:
    python -m pruebas_carga.medir --url http://localhost:8000 --etiqueta antes
Genera pruebas_carga/resultados/medicion_<etiqueta>.md y .json
"""
import argparse
import json
import statistics
import time
from datetime import datetime
from pathlib import Path

import httpx

CLAVE = "clave1234"


def token(http, correo):
    r = http.post("/auth/login", json={"correo": correo, "contrasena": CLAVE})
    r.raise_for_status()
    return r.json()["token"]


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--url", default="http://localhost:8000")
    p.add_argument("--etiqueta", default="medicion")
    p.add_argument("--repeticiones", type=int, default=20)
    a = p.parse_args()
    http = httpx.Client(base_url=a.url, timeout=120)

    admin = token(http, "angel@uniarrienda.co")
    arr = token(http, "carga.arrendador.grande@uniarrienda.co")
    est = token(http, "carga.estudiante.grande@uniarrienda.co")

    casos = [
        ("Búsqueda sin filtros (estudiante)", "/inmuebles", None),
        ("Búsqueda con filtros", "/inmuebles?wifi=true&precio_max=1500000&tipo=habitacion", None),
        ("Búsqueda por texto", "/inmuebles?texto=Chapinero", None),
        ("Mis inmuebles (arrendador con 60)", "/inmuebles/mios", arr),
        ("Solicitudes recibidas (arrendador grande)", "/solicitudes/recibidas", arr),
        ("Mis solicitudes (estudiante con 60)", "/solicitudes/mias", est),
        ("Admin · estadísticas", "/admin/estadisticas", admin),
        ("Admin · usuarios", "/admin/usuarios", admin),
        ("Admin · inmuebles", "/admin/inmuebles", admin),
        ("Admin · solicitudes", "/admin/solicitudes", admin),
        ("Admin · reservas", "/admin/reservas", admin),
        ("Admin · pagos", "/admin/pagos", admin),
    ]
    filas = []
    for nombre, ruta, tok in casos:
        cab = {"Authorization": f"Bearer {tok}"} if tok else {}
        http.get(ruta, headers=cab)  # calentamiento
        tiempos, ultima = [], None
        for _ in range(a.repeticiones):
            t = time.perf_counter()
            ultima = http.get(ruta, headers=cab)
            tiempos.append((time.perf_counter() - t) * 1000)
        cuerpo = ultima.json()
        n = len(cuerpo) if isinstance(cuerpo, list) else 1
        tiempos.sort()
        filas.append({
            "endpoint": nombre, "ruta": ruta, "estado_http": ultima.status_code,
            "mediana_ms": round(statistics.median(tiempos), 1),
            "p95_ms": round(tiempos[int(len(tiempos) * 0.95) - 1], 1),
            "filas": n, "total": ultima.headers.get("X-Total-Count"),
            "kb": round(len(ultima.content) / 1024, 1),
            "consultas_sql": ultima.headers.get("X-Consultas-SQL", "—"),
        })
        print(f"{nombre:45} {filas[-1]['mediana_ms']:>8} ms  p95 {filas[-1]['p95_ms']:>8} ms  "
              f"{n:>5} filas  {filas[-1]['kb']:>8} KB  SQL {filas[-1]['consultas_sql']}")

    salida = Path("pruebas_carga/resultados")
    salida.mkdir(parents=True, exist_ok=True)
    datos = {"fecha": datetime.now().isoformat(timespec="seconds"), "etiqueta": a.etiqueta,
             "repeticiones": a.repeticiones, "resultados": filas}
    (salida / f"medicion_{a.etiqueta}.json").write_text(json.dumps(datos, ensure_ascii=False, indent=2), encoding="utf-8")
    md = [f"# Medición «{a.etiqueta}» · {datos['fecha']}", "",
          f"{a.repeticiones} peticiones por endpoint, una tras otra.", "",
          "| Endpoint | Mediana (ms) | p95 (ms) | Filas | Tamaño (KB) | Consultas SQL |",
          "| --- | ---: | ---: | ---: | ---: | ---: |"]
    md += [f"| {f['endpoint']} | {f['mediana_ms']} | {f['p95_ms']} | {f['filas']} | {f['kb']} | {f['consultas_sql']} |"
           for f in filas]
    (salida / f"medicion_{a.etiqueta}.md").write_text("\n".join(md) + "\n", encoding="utf-8")
    print(f"\nGuardado en {salida}/medicion_{a.etiqueta}.md")


if __name__ == "__main__":
    main()
