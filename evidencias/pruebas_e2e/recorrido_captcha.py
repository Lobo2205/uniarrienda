"""E2E del captcha en login y registro con un widget de Turnstile simulado."""
from pathlib import Path
from playwright.sync_api import expect, sync_playwright

WEB = "http://localhost:5173"
OUT = Path("/home/claude/ua/prueba_web/capturas")
FALSO = """window.turnstile = { render(el, o) {
  const b = document.createElement('label'); b.style.cssText='display:flex;gap:8px;align-items:center;border:1px solid #ccc;padding:12px;border-radius:6px;width:280px;font:14px sans-serif';
  b.innerHTML = '<input type=checkbox aria-label="No soy un robot"> No soy un robot <small style="margin-left:auto">Turnstile</small>';
  b.querySelector('input').onchange = () => o.callback('XXXX.DUMMY.TOKEN.XXXX'); el.appendChild(b); return 'w1'; },
  remove(id) {} };"""

with sync_playwright() as p:
    nav = p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--no-sandbox"])
    page = nav.new_context(viewport={"width": 1366, "height": 900}, locale="es-CO").new_page()
    page.route("https://challenges.cloudflare.com/**", lambda r: r.fulfill(body=FALSO, content_type="text/javascript"))

    page.goto(f"{WEB}/login")
    page.get_by_role("button", name="Laura · estudiante").click()
    expect(page.get_by_label("No soy un robot")).to_be_visible()
    page.get_by_role("button", name="Iniciar sesión").click()
    expect(page.get_by_text("Confirma que no eres un robot")).to_be_visible()   # bloquea sin captcha
    page.screenshot(path=str(OUT / "captcha_01_login.png"))
    page.get_by_label("No soy un robot").check()
    page.get_by_role("textbox", name="Contraseña").fill("mala-clave")
    page.get_by_role("button", name="Iniciar sesión").click()
    expect(page.get_by_text("Correo o contraseña incorrectos").or_(page.get_by_text("incorrect"))).to_be_visible()
    expect(page.get_by_label("No soy un robot")).not_to_be_checked()  # se reinicia: el token era de un solo uso
    page.get_by_role("textbox", name="Contraseña").fill("clave1234")
    page.get_by_label("No soy un robot").check()
    page.get_by_role("button", name="Iniciar sesión").click()
    page.wait_for_url("**/inicio")
    print("login con captcha OK")

    page.context.clear_cookies(); page.evaluate("localStorage.clear()")
    page.goto(f"{WEB}/registro")
    page.get_by_label("Nombre completo").fill("Ana Captcha")
    page.get_by_label("Correo").fill("ana.captcha@test.co")
    page.get_by_label("Teléfono").fill("3001112233")
    page.get_by_role("textbox", name="Contraseña").fill("clave1234")
    page.get_by_label("Universidad").fill("Universidad Nacional")
    page.get_by_role("button", name="Crear cuenta").click()
    expect(page.get_by_text("Confirma que no eres un robot")).to_be_visible()
    page.get_by_label("No soy un robot").check()
    page.get_by_role("button", name="Crear cuenta").click()
    page.wait_for_url(lambda u: "/registro" not in u)
    page.screenshot(path=str(OUT / "captcha_02_registrado.png"))
    print("registro con captcha OK")
    nav.close()
