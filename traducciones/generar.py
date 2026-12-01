"""Genera los diccionarios de inglés de la web y de la app desde un solo archivo: traducciones/en.json.

Uso (desde la carpeta del proyecto):  python traducciones/generar.py
Para agregar un texto: escríbelo en español con tr('...') en el código, agrega la pareja en en.json
y vuelve a correr este script.
"""
import json
from pathlib import Path

raiz = Path(__file__).resolve().parent.parent
en = json.loads((raiz / "traducciones" / "en.json").read_text(encoding="utf-8"))

(raiz / "web" / "src" / "nucleo" / "traducciones_en.json").write_text(
    json.dumps(en, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def dart(s: str) -> str:
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$").replace("\n", "\\n") + "'"


lineas = [f"  {dart(k)}: {dart(v)}," for k, v in en.items()]
(raiz / "app_flutter" / "lib" / "nucleo" / "traducciones_en.dart").write_text(
    "// Generado por traducciones/generar.py desde traducciones/en.json. No editar a mano.\n"
    "const Map<String, String> traduccionesEn = {\n" + "\n".join(lineas) + "\n};\n", encoding="utf-8")
print(f"{len(en)} traducciones → web y app")
