"""Pruebas del almacén de fotos: disco local y Supabase Storage simulado."""
import httpx
import pytest
from fastapi.testclient import TestClient

from app.adaptadores.salida.almacen_fotos import AlmacenLocal, AlmacenSupabase, ErrorAlmacen
from app.infraestructura.dependencias import almacen_fotos
from app.main import app


def _supabase(clave, codigo=200):
    pedidos = []

    def manejar(p: httpx.Request):
        pedidos.append(p)
        return httpx.Response(codigo, json={"Key": "fotos/x"})

    return AlmacenSupabase("https://abc.supabase.co/", clave, "fotos",
                           cliente=httpx.Client(transport=httpx.MockTransport(manejar))), pedidos


def test_local_guarda_en_disco(tmp_path):
    url = AlmacenLocal(str(tmp_path), "http://localhost:8000/").guardar("a.jpg", b"123", "image/jpeg")
    assert url == "http://localhost:8000/media/a.jpg"
    assert (tmp_path / "a.jpg").read_bytes() == b"123"


def test_supabase_clave_nueva_solo_apikey():
    almacen, pedidos = _supabase("sb_secret_abc")
    url = almacen.guardar("a.jpg", b"123", "image/jpeg")
    assert url == "https://abc.supabase.co/storage/v1/object/public/fotos/a.jpg"
    p = pedidos[0]
    assert str(p.url) == "https://abc.supabase.co/storage/v1/object/fotos/a.jpg" and p.method == "POST"
    assert p.headers["apikey"] == "sb_secret_abc" and "authorization" not in p.headers
    assert p.headers["content-type"] == "image/jpeg" and p.content == b"123"


def test_supabase_clave_antigua_tambien_bearer():
    almacen, pedidos = _supabase("eyJhbGciOi.jwt.antiguo")
    almacen.guardar("a.png", b"1", "image/png")
    assert pedidos[0].headers["authorization"] == "Bearer eyJhbGciOi.jwt.antiguo"


def test_supabase_error_se_reporta():
    almacen, _ = _supabase("sb_secret_abc", codigo=404)
    with pytest.raises(ErrorAlmacen):
        almacen.guardar("a.jpg", b"1", "image/jpeg")


def test_ruta_usa_el_almacen_y_maneja_fallas():
    cliente = TestClient(app)
    r = cliente.post("/auth/registro", json={"nombre": "Foto", "correo": "foto.arr@test.co", "contrasena": "clave1234",
                                             "telefono": "3001234567", "rol": "arrendador"})
    h = {"Authorization": f"Bearer {r.json()['token']}"}
    almacen, pedidos = _supabase("sb_secret_abc")
    app.dependency_overrides[almacen_fotos] = lambda: almacen
    try:
        r = cliente.post("/fotos", headers=h, files={"archivo": ("x.jpg", b"\xff\xd8datos", "image/jpeg")})
        assert r.status_code == 201 and r.json()["url"].startswith("https://abc.supabase.co/storage/v1/object/public/fotos/")
        caido, _ = _supabase("sb_secret_abc", codigo=500)
        app.dependency_overrides[almacen_fotos] = lambda: caido
        r = cliente.post("/fotos", headers=h, files={"archivo": ("x.jpg", b"\xff\xd8datos", "image/jpeg")})
        assert r.status_code == 502 and "No se pudo guardar la foto" in r.json()["detail"]
    finally:
        app.dependency_overrides.clear()
