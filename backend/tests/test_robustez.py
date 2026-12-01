"""Pruebas de regresión de los errores que encontraron las pruebas de carga (pruebas_carga/).

Cada prueba corresponde a una falla real que existía antes de la corrección.
"""
import uuid

from fastapi.testclient import TestClient

from app.main import app

cliente = TestClient(app)
FECHA = {"fecha_inicio": "2027-02-01T00:00:00"}


def usuario(rol):
    r = cliente.post("/auth/registro", json={
        "nombre": "Robustez", "correo": f"rob.{uuid.uuid4().hex[:10]}@test.co", "contrasena": "clave1234",
        "telefono": "3001234567", "rol": rol,
        "universidad": "Universidad Nacional de Colombia" if rol == "estudiante" else None})
    assert r.status_code == 201, r.text
    return {"Authorization": f"Bearer {r.json()['token']}"}


def inmueble(cab, **cambios):
    datos = {"titulo": "Habitación robustez", "precio": 700000, "tipo": "habitacion", "direccion": "Calle 1 # 2-3",
             "barrio": "Teusaquillo", "fotografias": [{"url": "https://picsum.photos/seed/r/800/600", "espacio": "sala"}]}
    datos.update(cambios)
    return cliente.post("/inmuebles", json=datos, headers=cab)


def test_textos_y_valores_fuera_de_rango_responden_422_y_no_500():
    arr = usuario("arrendador")
    x = lambda n: "x" * n  # noqa: E731
    casos = [
        {"barrio": x(300)}, {"direccion": x(500)}, {"descripcion": x(6000)}, {"precio": 10_000_000_000_000},
        {"latitud": 200, "longitud": -74}, {"requisitos": [x(1000)]}, {"requisitos": ["No fumar"] * 50},
        {"fotografias": [{"url": "https://x.co/" + x(1000), "espacio": "sala"}]},
        {"fotografias": [{"url": "https://x.co/a.jpg", "espacio": x(200)}]},
        {"fotografias": [{"url": f"https://x.co/{i}.jpg", "espacio": "sala"} for i in range(30)]},
    ]
    for cambio in casos:
        r = inmueble(arr, **cambio)
        assert r.status_code == 422, (list(cambio), r.status_code)
    r = cliente.post("/auth/registro", json={"nombre": "Largo", "correo": "largo@test.co", "contrasena": "clave1234",
                                             "telefono": "3001234567", "rol": "estudiante", "universidad": x(500)})
    assert r.status_code == 422
    assert cliente.put("/usuarios/yo", json={"nombre": x(500)}, headers=arr).status_code == 422


def test_busqueda_paginada_con_total_en_encabezado():
    arr = usuario("arrendador")
    for i in range(7):
        assert inmueble(arr, titulo=f"Paginación {uuid.uuid4().hex[:6]} {i}", barrio="BarrioPaginado").status_code == 201
    r1 = cliente.get("/inmuebles", params={"barrio": "BarrioPaginado", "limite": 3})
    r2 = cliente.get("/inmuebles", params={"barrio": "BarrioPaginado", "limite": 3, "desplazamiento": 3})
    r3 = cliente.get("/inmuebles", params={"barrio": "BarrioPaginado", "limite": 3, "desplazamiento": 6})
    assert r1.headers["X-Total-Count"] == "7"
    assert [len(r.json()) for r in (r1, r2, r3)] == [3, 3, 1]
    ids = [i["id_inmueble"] for r in (r1, r2, r3) for i in r.json()]
    assert len(set(ids)) == 7  # las páginas no repiten ni saltan resultados
    assert cliente.get("/inmuebles", params={"limite": 100000}).status_code == 422
    assert cliente.get("/inmuebles", params={"desplazamiento": -1}).status_code == 422
    assert len(cliente.get("/inmuebles").json()) <= 50  # por defecto, una página


def test_no_se_aprueban_dos_solicitudes_del_mismo_inmueble():
    arr, e1, e2 = usuario("arrendador"), usuario("estudiante"), usuario("estudiante")
    id_inm = inmueble(arr).json()["id_inmueble"]
    s1 = cliente.post("/solicitudes", json={"inmueble_id": id_inm}, headers=e1).json()["id_solicitud"]
    s2 = cliente.post("/solicitudes", json={"inmueble_id": id_inm}, headers=e2).json()["id_solicitud"]
    res = cliente.post(f"/solicitudes/{s1}/aprobar", json=FECHA, headers=arr)
    assert res.status_code == 201
    r = cliente.post(f"/solicitudes/{s2}/aprobar", json=FECHA, headers=arr)
    assert r.status_code == 409 and "reserva en curso" in r.json()["detail"]
    # La segunda solicitud sigue pendiente (no quedó aprobada sin reserva)
    pendiente = [s for s in cliente.get("/solicitudes/recibidas", headers=arr).json() if s["id_solicitud"] == s2][0]
    assert pendiente["estado"] == "pendiente" and pendiente["id_reserva"] is None
    # Si la primera reserva se cancela, ya se puede aprobar la otra
    assert cliente.post(f"/reservas/{res.json()['id_reserva']}/cancelar", headers=arr).status_code == 200
    assert cliente.post(f"/solicitudes/{s2}/aprobar", json=FECHA, headers=arr).status_code == 201


def test_listas_de_solicitudes_traen_los_datos_enriquecidos_en_pocas_consultas():
    arr, est = usuario("arrendador"), usuario("estudiante")
    ids = [inmueble(arr, titulo=f"Enriquecido {i}").json()["id_inmueble"] for i in range(4)]
    for i in ids:
        cliente.post("/solicitudes", json={"inmueble_id": i}, headers=est)
    aprobada = cliente.get("/solicitudes/recibidas", headers=arr).json()[0]
    cliente.post(f"/solicitudes/{aprobada['id_solicitud']}/aprobar", json=FECHA, headers=arr)
    recibidas = cliente.get("/solicitudes/recibidas", headers=arr).json()
    assert len(recibidas) == 4
    assert all(s["inmueble_titulo"].startswith("Enriquecido") and s["estudiante_nombre"] == "Robustez"
               and s["inmueble_foto"] for s in recibidas)
    assert sum(1 for s in recibidas if s["id_reserva"]) == 1
    mias = cliente.get("/solicitudes/mias", headers=est).json()
    assert len(mias) == 4 and all(s["inmueble_precio"] == 700000 for s in mias)


def test_listas_del_admin_paginadas():
    from app.adaptadores.salida.repositorio_usuarios_sql import RepositorioUsuariosSQL
    from app.adaptadores.salida.seguridad import HasherBcrypt
    from app.aplicacion.administracion import CrearAdministrador, DatosAdministrador
    from app.infraestructura.base_datos import FabricaSesiones

    correo = f"admin.rob.{uuid.uuid4().hex[:6]}@test.co"
    sesion = FabricaSesiones()
    CrearAdministrador(RepositorioUsuariosSQL(sesion), HasherBcrypt()).ejecutar(
        None, DatosAdministrador("Admin", correo, "clave1234", "3000000000"))
    sesion.close()
    adm = {"Authorization": "Bearer " + cliente.post("/auth/login", json={"correo": correo, "contrasena": "clave1234"}).json()["token"]}
    for ruta in ["/admin/usuarios", "/admin/inmuebles", "/admin/solicitudes", "/admin/reservas", "/admin/pagos"]:
        r = cliente.get(ruta, params={"limite": 2}, headers=adm)
        assert r.status_code == 200 and len(r.json()) <= 2 and "X-Total-Count" in r.headers, ruta
    total = int(cliente.get("/admin/usuarios", params={"limite": 1}, headers=adm).headers["X-Total-Count"])
    assert total >= 3
    assert cliente.get("/admin/usuarios", params={"limite": 1000}, headers=adm).status_code == 422
