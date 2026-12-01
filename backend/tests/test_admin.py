"""Pruebas del rol administrador."""
from fastapi.testclient import TestClient

from app.adaptadores.salida.repositorio_usuarios_sql import RepositorioUsuariosSQL
from app.adaptadores.salida.seguridad import HasherBcrypt
from app.aplicacion.administracion import CrearAdministrador, DatosAdministrador
from app.infraestructura.base_datos import FabricaSesiones
from app.main import app

cliente = TestClient(app)
INMUEBLE = {
    "titulo": "Apartaestudio de prueba admin", "descripcion": "", "precio": 900000, "tipo": "apartaestudio",
    "direccion": "Calle 1 # 2-3", "barrio": "Usaquén", "latitud": 4.70, "longitud": -74.03,
    "fotografias": [{"url": "https://picsum.photos/seed/adm/800/600", "espacio": "sala"}],
}


def _auth(r):
    assert r.status_code in (200, 201), r.text
    return {"Authorization": f"Bearer {r.json()['token']}"}


def registrar(correo, rol, universidad=None):
    return _auth(cliente.post("/auth/registro", json={
        "nombre": "Prueba", "correo": correo, "contrasena": "clave1234", "telefono": "3001234567",
        "rol": rol, "universidad": universidad}))


def crear_primer_admin(correo):
    sesion = FabricaSesiones()
    try:
        CrearAdministrador(RepositorioUsuariosSQL(sesion), HasherBcrypt()).ejecutar(
            None, DatosAdministrador("Angel", correo, "clave1234", "3000000000"))
    finally:
        sesion.close()
    return _auth(cliente.post("/auth/login", json={"correo": correo, "contrasena": "clave1234"}))


def test_panel_y_acciones_del_admin():
    admin = crear_primer_admin("Angel.Prueba@uniarrienda.co")  # el correo se guarda en minúscula
    arr = registrar("arr.adm@test.co", "arrendador")
    est = registrar("est.adm@test.co", "estudiante", "Universidad de los Andes")

    # Nadie se registra como administrador desde la app, y los demás roles no entran a /admin
    assert cliente.post("/auth/registro", json={"nombre": "Xavier", "correo": "x@test.co", "contrasena": "clave1234",
                                                "telefono": "3001234567", "rol": "administrador"}).status_code == 400
    assert cliente.get("/admin/estadisticas", headers=arr).status_code == 403
    assert cliente.get("/admin/usuarios", headers=est).status_code == 403
    assert cliente.get("/admin/estadisticas").status_code == 401
    assert cliente.get("/usuarios/yo", headers=admin).json()["rol"] == "administrador"

    # Datos de prueba: un inmueble con una solicitud pendiente
    inm = cliente.post("/inmuebles", json=INMUEBLE, headers=arr).json()
    id_inm = inm["id_inmueble"]
    id_sol = cliente.post("/solicitudes", json={"inmueble_id": id_inm}, headers=est).json()["id_solicitud"]

    e = cliente.get("/admin/estadisticas", headers=admin).json()
    assert e["administradores"] >= 1 and e["solicitudes_pendientes"] >= 1 and e["inmuebles_disponibles"] >= 1

    # Listados con filtros
    arrendadores = cliente.get("/admin/usuarios", params={"rol": "arrendador", "texto": "arr.adm"}, headers=admin).json()
    assert len(arrendadores) == 1 and arrendadores[0]["inmuebles"] == 1
    fila = [i for i in cliente.get("/admin/inmuebles", headers=admin).json() if i["id_inmueble"] == id_inm][0]
    assert fila["arrendador_nombre"] == "Prueba" and fila["foto"].startswith("https://")
    sol = [s for s in cliente.get("/admin/solicitudes", headers=admin).json() if s["id_solicitud"] == id_sol][0]
    assert sol["inmueble_titulo"] == INMUEBLE["titulo"] and sol["estado"] == "pendiente"

    # Suspender: sale de la búsqueda, rechaza la solicitud pendiente y el arrendador no puede reactivarlo
    r = cliente.patch(f"/admin/inmuebles/{id_inm}/suspension", json={"suspendido": True}, headers=admin)
    assert r.status_code == 200 and r.json()["estado"] == "suspendido" and r.json()["disponibilidad"] is False
    assert all(i["id_inmueble"] != id_inm for i in cliente.get("/inmuebles").json())
    assert cliente.get("/solicitudes/mias", headers=est).json()[0]["estado"] == "rechazada"
    assert cliente.patch(f"/inmuebles/{id_inm}/disponibilidad", json={"disponible": True}, headers=arr).status_code == 400
    assert cliente.post("/solicitudes", json={"inmueble_id": id_inm}, headers=est).status_code == 400
    assert len(cliente.get("/admin/inmuebles", params={"estado": "suspendido"}, headers=admin).json()) >= 1

    # Reactivar
    r = cliente.patch(f"/admin/inmuebles/{id_inm}/suspension", json={"suspendido": False}, headers=admin)
    assert r.json()["estado"] == "publicado" and r.json()["disponibilidad"] is True

    # Reserva vigente: impide eliminar el inmueble y a los usuarios involucrados
    id_sol2 = cliente.post("/solicitudes", json={"inmueble_id": id_inm}, headers=est).json()["id_solicitud"]
    id_res = cliente.post(f"/solicitudes/{id_sol2}/aprobar", json={"fecha_inicio": "2027-02-01T00:00:00"},
                          headers=arr).json()["id_reserva"]
    pago = cliente.post(f"/reservas/{id_res}/iniciar-pago", headers=arr).json()
    cliente.get(pago["url_pago"].replace("http://localhost:8000", ""))  # pago aprobado con la pasarela falsa

    assert any(x["id_reserva"] == id_res and x["pago_estado"] == "aprobado"
               for x in cliente.get("/admin/reservas", headers=admin).json())
    pagos = cliente.get("/admin/pagos", params={"estado": "aprobado"}, headers=admin).json()
    assert any(p["reserva_id"] == id_res and p["estudiante_nombre"] == "Prueba" for p in pagos)
    assert cliente.get("/admin/estadisticas", headers=admin).json()["ingresos"] >= 900000

    assert cliente.delete(f"/admin/inmuebles/{id_inm}", headers=admin).status_code == 409
    id_est = cliente.get("/usuarios/yo", headers=est).json()["id_usuario"]
    assert cliente.delete(f"/admin/usuarios/{id_est}", headers=admin).status_code == 409

    # Un usuario sin reservas sí se elimina, junto con su inmueble
    arr2 = registrar("arr2.adm@test.co", "arrendador")
    id_arr2 = cliente.get("/usuarios/yo", headers=arr2).json()["id_usuario"]
    id_inm2 = cliente.post("/inmuebles", json=INMUEBLE, headers=arr2).json()["id_inmueble"]
    assert cliente.delete(f"/admin/usuarios/{id_arr2}", headers=admin).status_code == 204
    assert cliente.get(f"/inmuebles/{id_inm2}").status_code == 404
    assert cliente.delete(f"/admin/usuarios/{id_arr2}", headers=admin).status_code == 404
    assert cliente.get("/usuarios/yo", headers=arr2).status_code == 401

    # El admin no se elimina a sí mismo, y crea a otro admin que puede entrar
    id_admin = cliente.get("/usuarios/yo", headers=admin).json()["id_usuario"]
    assert cliente.delete(f"/admin/usuarios/{id_admin}", headers=admin).status_code == 400
    nuevo = {"nombre": "Segundo Admin", "correo": "admin2@test.co", "contrasena": "clave1234", "telefono": "3009998877"}
    assert cliente.post("/admin/administradores", json=nuevo, headers=arr).status_code == 403
    r = cliente.post("/admin/administradores", json=nuevo, headers=admin)
    assert r.status_code == 201 and r.json()["rol"] == "administrador"
    assert cliente.post("/admin/administradores", json=nuevo, headers=admin).status_code == 409
    admin2 = _auth(cliente.post("/auth/login", json={"correo": "admin2@test.co", "contrasena": "clave1234"}))
    assert cliente.get("/admin/estadisticas", headers=admin2).status_code == 200

    # Inmueble sin reserva vigente: el admin lo elimina (borrado lógico)
    id_inm3 = cliente.post("/inmuebles", json=INMUEBLE, headers=arr).json()["id_inmueble"]
    assert cliente.delete(f"/admin/inmuebles/{id_inm3}", headers=admin).status_code == 204
    assert cliente.get(f"/inmuebles/{id_inm3}").status_code == 404
