"""Adaptador de salida: asistente con reglas locales (sin internet y sin clave).

Se usa cuando no hay GEMINI_API_KEY o cuando Gemini falla (sin conexión, cuota agotada, respuesta rara).
Así la función de IA nunca deja a la persona sin respuesta.
"""
import re
import unicodedata
from typing import List, Optional, Tuple

from app.puertos.asistente_ia import (
    AsistenteIA, BusquedaInterpretada, DatosParaDescripcion, DescripcionGenerada,
)

# Barrios frecuentes de estudiantes en Bogotá. Se suman a los barrios que ya existen en la base.
BARRIOS_BOGOTA = [
    "Chapinero", "Chapinero Alto", "Quinta Camacho", "Teusaquillo", "Galerías", "Palermo", "La Soledad",
    "Park Way", "La Candelaria", "Las Aguas", "Centro Internacional", "La Macarena", "Usaquén", "Cedritos",
    "Santa Bárbara", "Chicó", "Rosales", "Suba", "Niza", "Engativá", "Normandía", "Modelia", "Salitre",
    "Ciudad Salitre", "Fontibón", "Kennedy", "Bosa", "Marly", "Lourdes", "Nicolás de Federmán", "El Campín",
]

# Universidad → palabra del barrio cercano (se usa solo si la persona no nombró un barrio).
UNIVERSIDADES = [
    (r"javeriana", "Chapinero"),
    (r"pedagogica", "Chapinero"),
    (r"(universidad nacional|la nacional|\bunal\b)", "Teusaquillo"),
    (r"(los andes|uniandes)", "Candelaria"),
    (r"externado", "Candelaria"),
    (r"(el rosario|urosario)", "Candelaria"),
]

TIPOS = [  # (patrón, tipo). Se toma el que aparece primero en la frase.
    (r"\b(apartaestudios?|aparta estudios?|monoambientes?|loft)\b", "apartaestudio"),
    (r"\b(habitacion(es)?|cuartos?|piezas?|alcobas?)\b", "habitacion"),
    (r"\b(apartamentos?|aptos?|apto\.)", "apartamento"),
    (r"\bcasas?\b", "casa"),
]

PALABRAS_CLAVE = [  # (patrón en texto normalizado, palabra que se busca en título/descripción)
    (r"amoblad", "amoblad"), (r"amueblad", "amueblad"), (r"bano privado", "baño privado"),
    (r"balcon", "balc"), (r"terraza", "terraza"),
]

NOMBRE_TIPO = {"habitacion": "Habitación", "apartamento": "Apartamento", "apartaestudio": "Apartaestudio",
               "casa": "Casa"}
FEMENINO = {"habitacion", "casa"}

_MONTO = r"(\d+(?:[.,]\d+)*)\s*(millones|millon|mill|mil|k|lucas?|pesos)?\b"


def normalizar(texto: str) -> str:
    """Minúsculas y sin tildes, para comparar sin importar cómo se escribió."""
    sin_tildes = unicodedata.normalize("NFD", texto)
    sin_tildes = "".join(c for c in sin_tildes if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", sin_tildes.lower()).strip()


def _a_pesos(numero: str, unidad: Optional[str]) -> Optional[int]:
    unidad = (unidad or "").strip()
    if unidad.startswith("mill"):
        return int(float(numero.replace(",", ".")) * 1_000_000)
    if unidad in ("mil", "k", "luca", "lucas"):
        return int(float(numero.replace(",", ".")) * 1_000)
    valor = int(re.sub(r"[.,]", "", numero))
    return valor if valor >= 50_000 else None  # "2 habitaciones" no es un precio


def _precios(t: str) -> Tuple[Optional[int], Optional[int]]:
    t = (t.replace("millon y medio", "1.5 millones").replace("medio millon", "500 mil")
          .replace("un millon", "1 millon"))
    entre = re.search(rf"entre\s+{_MONTO}\s*(?:y|a)\s+{_MONTO}", t)
    if entre:
        n1, u1, n2, u2 = entre.groups()
        a, b = _a_pesos(n1, u1 or u2), _a_pesos(n2, u2)
        if a and b:
            return min(a, b), max(a, b)
    minimo = maximo = None
    for m in re.finditer(_MONTO, t):
        valor = _a_pesos(*m.groups())
        if not valor:
            continue
        antes = t[max(0, m.start() - 25):m.start()]
        if re.search(r"(no mas de|menos de|maximo|max\.?|hasta|por debajo de|menor a|tope|presupuesto)\s*\$?\s*$", antes):
            maximo = valor
        elif re.search(r"(mas de|minimo|desde|mayor a|arriba de|por encima de)\s*\$?\s*$", antes):
            minimo = valor
        else:
            maximo = valor  # "habitación de 900 mil" → se entiende como tope
    return minimo, maximo


def _negado(t: str, inicio: int) -> bool:
    return bool(re.search(r"\b(sin|no|ni)\b[^,.]{0,12}$", t[max(0, inicio - 16):inicio]))


def _con(t: str, patron: str) -> Optional[bool]:
    m = re.search(patron, t)
    return True if m and not _negado(t, m.start()) else None


def _tipo(t: str) -> Optional[str]:
    encontrados = [(m.start(), tipo) for patron, tipo in TIPOS if (m := re.search(patron, t))]
    return min(encontrados)[1] if encontrados else None


def _barrio(t: str, conocidos: List[str]) -> Optional[str]:
    candidatos = {normalizar(b): b.strip() for b in [*BARRIOS_BOGOTA, *conocidos] if b and b.strip()}
    hallados = [original for norm, original in candidatos.items() if re.search(rf"\b{re.escape(norm)}\b", t)]
    if hallados:
        return max(hallados, key=len)  # "Quinta Camacho" gana sobre "Camacho"
    for patron, barrio in UNIVERSIDADES:
        if re.search(patron, t):
            return barrio
    return None


class AsistenteReglas(AsistenteIA):
    @property
    def proveedor(self) -> str:
        return "reglas"

    def interpretar_busqueda(self, texto: str, barrios_conocidos: List[str]) -> BusquedaInterpretada:
        t = normalizar(texto)
        minimo, maximo = _precios(t)
        clave = next((palabra for patron, palabra in PALABRAS_CLAVE if re.search(patron, t)), None)
        return BusquedaInterpretada(
            tipo=_tipo(t), precio_min=minimo, precio_max=maximo, barrio=_barrio(t, barrios_conocidos),
            wifi=_con(t, r"\b(wifi|wi fi|wi-fi|internet)\b"),
            mascotas=_con(t, r"\b(mascotas?|perr[oa]s?|perrit[oa]s?|gat[oa]s?|gatit[oa]s?|gatic[oa]s?)\b"),
            texto=clave, fuente="reglas",
        )

    def redactar_descripcion(self, d: DatosParaDescripcion) -> DescripcionGenerada:
        nombre = NOMBRE_TIPO.get(d.tipo, "Inmueble")
        barrio = d.barrio.strip() or "Bogotá"
        ubicado = "ubicada" if d.tipo in FEMENINO else "ubicado"
        articulo = "Una" if d.tipo in FEMENINO else "Un"

        destacados = [x for x, si in (("wifi", d.wifi), ("servicios incluidos", d.servicios_incluidos),
                                      ("mascotas permitidas", d.mascotas)) if si][:2]
        titulo = f"{nombre} en {barrio}" + (f" con {' y '.join(destacados)}" if destacados else "")

        partes = [f"{articulo} {nombre.lower()} {ubicado} en {barrio}, pensad{'a' if d.tipo in FEMENINO else 'o'} "
                  f"para estudiantes universitarios."]
        if d.tipo != "habitacion":
            partes.append(f"Cuenta con {d.habitaciones} habitaci{'ón' if d.habitaciones == 1 else 'ones'} "
                          f"y {d.banos} baño{'' if d.banos == 1 else 's'}.")
        elif d.banos:
            partes.append("Tiene acceso a baño" + (" y cocina." if d.cocina else "."))
        incluye = [x for x, si in (("wifi", d.wifi), ("cocina", d.cocina and d.tipo != "habitacion"),
                                   ("estacionamiento", d.estacionamiento)) if si]
        if incluye:
            partes.append("Incluye " + _enumerar(incluye) + ".")
        if d.servicios_incluidos:
            partes.append("Los servicios públicos están incluidos en el canon.")
        if d.mascotas:
            partes.append("Se aceptan mascotas.")
        notas = d.notas.strip()
        if notas:
            partes.append(notas[0].upper() + notas[1:] + ("" if notas.endswith((".", "!", "?")) else "."))
        partes.append(f"Canon mensual: ${d.precio:,.0f}".replace(",", ".") + ".")
        requisitos = [r.strip().rstrip(".") for r in d.requisitos if r.strip()]
        if requisitos:
            partes.append("Requisitos: " + _enumerar([r[0].lower() + r[1:] for r in requisitos]) + ".")
        partes.append("Escríbeme por UniArrienda para agendar una visita.")
        return DescripcionGenerada(titulo=titulo[:160], descripcion=" ".join(partes)[:5000], fuente="reglas")


def _enumerar(cosas: List[str]) -> str:
    return cosas[0] if len(cosas) == 1 else ", ".join(cosas[:-1]) + " y " + cosas[-1]
