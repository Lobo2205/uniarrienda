"""Pruebas del asistente de IA: reglas locales, Gemini simulado, respaldo y endpoints."""
import json

import httpx
import pytest
from fastapi.testclient import TestClient

from app.adaptadores.salida.asistente_gemini import AsistenteGemini
from app.adaptadores.salida.asistente_reglas import AsistenteReglas
from app.aplicacion.ia import _sanear
from app.main import app
from app.puertos.asistente_ia import BusquedaInterpretada, DatosParaDescripcion

reglas = AsistenteReglas()
cliente = TestClient(app)


@pytest.mark.parametrize("frase, esperado", [
    ("habitación en Chapinero con wifi por menos de 900 mil",
     dict(tipo="habitacion", barrio="Chapinero", wifi=True, precio_max=900_000)),
    ("apartaestudio cerca a la Javeriana que acepten gatos, máximo 1,2 millones",
     dict(tipo="apartaestudio", barrio="Chapinero", mascotas=True, precio_max=1_200_000)),
    ("casa entre 700 y 900 mil en Quinta Camacho",
     dict(tipo="casa", barrio="Quinta Camacho", precio_min=700_000, precio_max=900_000)),
    ("apto sin mascotas de 2 habitaciones desde 1.500.000",
     dict(tipo="apartamento", mascotas=None, precio_min=1_500_000, precio_max=None)),
    ("cuarto amoblado hasta $800.000", dict(tipo="habitacion", texto="amoblad", precio_max=800_000)),
    ("medio millón en Teusaquillo sin internet", dict(barrio="Teusaquillo", wifi=None, precio_max=500_000)),
    ("algo en Normandía", dict(barrio="Normandía")),  # barrio que viene de la base de datos
])
def test_reglas_entienden_frases(frase, esperado):
    r = reglas.interpretar_busqueda(frase, ["Normandía"])
    for clave, valor in esperado.items():
        assert getattr(r, clave) == valor, (frase, clave, r)


def test_reglas_redactan_con_los_datos():
    d = reglas.redactar_descripcion(DatosParaDescripcion(
        tipo="habitacion", barrio="Chapinero", precio=850_000, wifi=True, servicios_incluidos=True,
        requisitos=["Certificado de estudio"], notas="queda a 5 minutos de la Javeriana"))
    assert d.titulo == "Habitación en Chapinero con wifi y servicios incluidos"
    for parte in ("$850.000", "certificado de estudio", "Queda a 5 minutos de la Javeriana.", "incluidos en el canon"):
        assert parte in d.descripcion
    assert "mascotas" not in d.descripcion.lower()  # no inventa lo que no está en los datos


def test_saneamiento_descarta_valores_invalidos():
    r = _sanear(BusquedaInterpretada(tipo="castillo", precio_min=2_000_000, precio_max=500_000,
                                     wifi=False, mascotas="si", barrio="  ", fuente="gemini"))
    assert (r.tipo, r.precio_min, r.precio_max, r.wifi, r.mascotas, r.barrio) == (None, 500_000, 2_000_000, None, None, None)


def _gemini(respuesta):
    """Gemini simulado: devuelve `respuesta` (dict) o un código de error (int)."""
    pedidos = []

    def manejar(peticion: httpx.Request):
        pedidos.append(peticion)
        if isinstance(respuesta, int):
            return httpx.Response(respuesta, json={"error": {"message": "cuota"}})
        texto = respuesta if isinstance(respuesta, str) else json.dumps(respuesta)
        return httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": texto}]}}]})

    asistente = AsistenteGemini("clave-falsa", "gemini-prueba", reglas,
                                cliente=httpx.Client(transport=httpx.MockTransport(manejar)))
    return asistente, pedidos


def test_gemini_responde_y_se_usa_su_resultado():
    asistente, pedidos = _gemini({"tipo": "casa", "precio_max": 2_000_000, "barrio": "Usaquén"})
    r = asistente.interpretar_busqueda("casa en Usaquén de 2 millones", [])
    assert (r.tipo, r.precio_max, r.barrio, r.fuente) == ("casa", 2_000_000, "Usaquén", "gemini")
    assert pedidos[0].headers["x-goog-api-key"] == "clave-falsa"
    assert "gemini-prueba:generateContent" in str(pedidos[0].url)
    assert "<busqueda>casa en Usaquén de 2 millones</busqueda>" in pedidos[0].content.decode()


@pytest.mark.parametrize("falla", [429, 500, "esto no es json", '["lista"]'])
def test_si_gemini_falla_responden_las_reglas(falla):
    asistente, _ = _gemini(falla)
    r = asistente.interpretar_busqueda("habitación en Chapinero", [])
    assert (r.tipo, r.barrio, r.fuente) == ("habitacion", "Chapinero", "reglas")
    d = asistente.redactar_descripcion(DatosParaDescripcion(tipo="casa", barrio="Suba", precio=1_000_000))
    assert d.fuente == "reglas" and d.titulo.startswith("Casa en Suba")


def test_gemini_redacta():
    asistente, pedidos = _gemini({"titulo": "Casa iluminada en Suba", "descripcion": "Casa amplia para estudiantes " * 3})
    d = asistente.redactar_descripcion(DatosParaDescripcion(tipo="casa", barrio="Suba", precio=1_000_000))
    assert (d.titulo, d.fuente) == ("Casa iluminada en Suba", "gemini")
    enviado = json.loads(pedidos[0].content)["contents"][0]["parts"][0]["text"]
    assert '"barrio": "Suba"' in enviado


def _registrar(correo, rol, universidad=None):
    r = cliente.post("/auth/registro", json={"nombre": "IA", "correo": correo, "contrasena": "clave1234",
                                            "telefono": "3001234567", "rol": rol, "universidad": universidad})
    assert r.status_code == 201, r.text
    return {"Authorization": f"Bearer {r.json()['token']}"}


def test_endpoints_ia():
    assert cliente.get("/ia/estado").json()["proveedor"] == "reglas"  # en pruebas no hay clave de Gemini

    r = cliente.post("/ia/busqueda", json={"texto": "habitación en Chapinero con wifi por menos de 900 mil"})
    assert r.status_code == 200, r.text
    assert r.json() | {} == {"tipo": "habitacion", "precio_min": None, "precio_max": 900000, "barrio": "Chapinero",
                             "wifi": True, "mascotas": None, "texto": None, "entendido": True, "fuente": "reglas"}
    assert cliente.post("/ia/busqueda", json={"texto": "algo bonito"}).json()["entendido"] is False
    assert cliente.post("/ia/busqueda", json={"texto": "ab"}).status_code == 400
    assert cliente.post("/ia/busqueda", json={"texto": "x" * 301}).status_code == 422

    datos = {"tipo": "apartaestudio", "barrio": "Teusaquillo", "precio": 1_100_000,
             "especificaciones": {"wifi": True, "cocina": True}, "notas": "tiene buena luz"}
    assert cliente.post("/ia/descripcion", json=datos).status_code == 401
    est = _registrar("ia.est@test.co", "estudiante", "Universidad Nacional")
    assert cliente.post("/ia/descripcion", json=datos, headers=est).status_code == 403
    arr = _registrar("ia.arr@test.co", "arrendador")
    r = cliente.post("/ia/descripcion", json=datos, headers=arr)
    assert r.status_code == 200, r.text
    assert r.json()["titulo"] == "Apartaestudio en Teusaquillo con wifi"
    assert "Tiene buena luz." in r.json()["descripcion"]
    assert cliente.post("/ia/descripcion", json=datos | {"precio": 0}, headers=arr).status_code == 422
