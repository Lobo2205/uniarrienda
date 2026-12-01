"""E2E de las dos funciones con IA en la web (sin clave de Gemini: responde el intérprete local)."""
from pathlib import Path
from playwright.sync_api import expect, sync_playwright

WEB = "http://localhost:5173"
OUT = Path("/home/claude/ua/prueba_web/capturas"); OUT.mkdir(parents=True, exist_ok=True)
errores = []

def ingresar(page, chip):
    page.goto(f"{WEB}/login"); page.get_by_role("button", name=chip).click()
    page.get_by_role("button", name="Iniciar sesión").click(); page.wait_for_url(lambda u: "/login" not in u)

with sync_playwright() as p:
    nav = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
    page = nav.new_context(viewport={"width": 1366, "height": 900}, locale="es-CO").new_page()
    page.on("console", lambda m: m.type == "error" and errores.append(m.text))
    page.on("pageerror", lambda e: errores.append(str(e)))

    # A) Búsqueda con lenguaje natural
    ingresar(page, "Laura · estudiante")
    page.goto(f"{WEB}/buscar")
    page.get_by_label("Describe lo que buscas").fill("habitación en Chapinero con wifi por menos de 900 mil")
    page.get_by_role("button", name="Buscar con IA").click()
    expect(page.get_by_text("Apliqué los filtros que entendí")).to_be_visible()
    page.wait_for_timeout(700)
    print("URL tras IA:", page.url)
    assert "tipo=habitacion" in page.url and "barrio=Chapinero" in page.url and "wifi=true" in page.url and "precio_max=900000" in page.url
    page.screenshot(path=str(OUT / "ia_01_busqueda.png"), full_page=True)
    page.get_by_label("Describe lo que buscas").fill("algo bonito")
    page.get_by_role("button", name="Buscar con IA").click()
    expect(page.get_by_text("No encontré tipo, barrio")).to_be_visible()
    page.goto(f"{WEB}/perfil"); page.get_by_role("button", name="Cerrar sesión").click()
    page.get_by_role("dialog").get_by_role("button", name="Salir").click()

    # B) Descripción al publicar
    ingresar(page, "Carlos · arrendador")
    page.goto(f"{WEB}/publicar")
    page.get_by_role("button", name="Usar una foto de ejemplo").click()
    page.get_by_role("button", name="Continuar").click()
    page.get_by_role("button", name="Apartaestudio").click()
    page.get_by_label("Título").fill("Apartaestudio")
    page.get_by_label("Precio mensual (COP)").fill("1100000")
    page.get_by_role("button", name="Continuar").click()
    page.get_by_label("Barrio").fill("Teusaquillo"); page.get_by_label("Dirección").fill("Calle 39 #20-10")
    page.get_by_role("button", name="Continuar").click()
    page.get_by_label("Wifi").locator("xpath=..").click()
    page.get_by_role("button", name="Continuar").click()
    page.get_by_role("button", name="Codeudor").click()
    page.get_by_role("button", name="Continuar").click()
    page.get_by_label("Qué quieres destacar").fill("queda a 5 minutos de la Nacional y tiene muy buena luz")
    page.get_by_role("button", name="Generar título y descripción").click()
    expect(page.locator(".sugerencia-ia")).to_be_visible()
    page.screenshot(path=str(OUT / "ia_02_sugerencia.png"), full_page=True)
    page.get_by_role("button", name="Usar esta versión").click()
    expect(page.get_by_role("heading", name="Apartaestudio en Teusaquillo con wifi")).to_be_visible()
    page.get_by_role("button", name="Publicar inmueble").click()
    page.wait_for_url("**/mis-inmuebles")
    expect(page.get_by_text("Apartaestudio en Teusaquillo con wifi")).to_be_visible()
    page.screenshot(path=str(OUT / "ia_03_publicado.png"), full_page=True)
    print("errores de consola:", errores)
    nav.close()
print("RECORRIDO IA OK")
