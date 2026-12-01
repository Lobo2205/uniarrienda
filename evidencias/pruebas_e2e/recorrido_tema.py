"""Capturas en modo oscuro de las pantallas principales + prueba del interruptor."""
import sys
from pathlib import Path
from playwright.sync_api import expect, sync_playwright

WEB = "http://localhost:5173"
OUT = Path("/home/claude/ua/prueba_web/capturas"); OUT.mkdir(exist_ok=True)
idioma = sys.argv[1] if len(sys.argv) > 1 else "es"
tema = sys.argv[2] if len(sys.argv) > 2 else "oscuro"
pref = f"{tema}_{idioma}"

def ingresar(page, chip):
    page.goto(f"{WEB}/login"); page.get_by_role("button", name=chip).click()
    page.locator("button[type=submit]").click(); page.wait_for_url(lambda u: "/login" not in u)

def salir(page):
    page.evaluate("localStorage.removeItem('ua_token')"); page.goto(f"{WEB}/login")

with sync_playwright() as p:
    nav = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
    ctx = nav.new_context(viewport={"width": 1366, "height": 860})
    ctx.add_init_script(f"localStorage.setItem('ua_tema','{tema}'); localStorage.setItem('ua_idioma','{idioma}')")
    page = ctx.new_page()
    page.goto(f"{WEB}/login"); page.wait_for_timeout(500)
    assert page.evaluate("document.documentElement.dataset.tema") == tema
    page.screenshot(path=str(OUT / f"{pref}_01_login.png"))
    ingresar(page, "Laura · estudiante" if idioma == "es" else "Laura · student")
    page.wait_for_timeout(600); page.screenshot(path=str(OUT / f"{pref}_02_inicio.png"), full_page=True)
    page.goto(f"{WEB}/buscar?wifi=true"); page.wait_for_timeout(700)
    page.screenshot(path=str(OUT / f"{pref}_03_buscar.png"), full_page=True)
    page.goto(f"{WEB}/inmuebles/1"); page.wait_for_timeout(800)
    page.screenshot(path=str(OUT / f"{pref}_04_detalle.png"), full_page=True)
    page.goto(f"{WEB}/mis-solicitudes"); page.wait_for_timeout(600)
    page.screenshot(path=str(OUT / f"{pref}_05_solicitudes.png"), full_page=True)
    salir(page)
    ingresar(page, "Carlos · arrendador" if idioma == "es" else "Carlos · landlord")
    page.wait_for_timeout(600); page.screenshot(path=str(OUT / f"{pref}_06_panel.png"), full_page=True)
    page.goto(f"{WEB}/publicar"); page.wait_for_timeout(500)
    page.screenshot(path=str(OUT / f"{pref}_07_publicar.png"), full_page=True)
    page.goto(f"{WEB}/solicitudes"); page.wait_for_timeout(600)
    page.screenshot(path=str(OUT / f"{pref}_08_recibidas.png"), full_page=True)
    salir(page)
    page.goto(f"{WEB}/login")
    page.locator("#correo").fill("angel@uniarrienda.co")
    page.locator("#clave").fill("clave1234"); page.locator("button[type=submit]").click()
    page.wait_for_url(lambda u: "/login" not in u); page.wait_for_timeout(800)
    page.screenshot(path=str(OUT / f"{pref}_09_admin.png"), full_page=True)
    page.goto(f"{WEB}/admin/actividad"); page.wait_for_timeout(800)
    page.screenshot(path=str(OUT / f"{pref}_10_actividad.png"), full_page=True)
    # El interruptor cambia el tema y se recuerda
    page.get_by_role("switch").click()
    otro = "claro" if tema == "oscuro" else "oscuro"
    assert page.evaluate("document.documentElement.dataset.tema") == otro
    assert page.evaluate("localStorage.getItem('ua_tema')") == otro
    faltan = page.evaluate("[...window.__sinTraducir]")
    print("sin traducir:", len(faltan)); Path(f"/tmp/faltan_{idioma}.txt").write_text("\n".join(sorted(faltan)))
    nav.close()
print("OK", pref)
