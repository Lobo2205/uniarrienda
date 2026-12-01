"""Casos de uso con IA.

A) InterpretarBusqueda: frase libre del estudiante → filtros de búsqueda.
B) RedactarDescripcion: datos del inmueble → título y descripción sugeridos para el arrendador.

Aquí se valida y se limpia lo que devuelva el asistente (sea Gemini o reglas): la IA puede equivocarse,
pero el negocio solo deja pasar valores válidos.
"""
from typing import Optional

from app.dominio.errores import ErrorDominio, NoAutorizado
from app.dominio.inmueble import TipoInmueble
from app.dominio.usuario import Usuario
from app.puertos.asistente_ia import (
    AsistenteIA, BusquedaInterpretada, DatosParaDescripcion, DescripcionGenerada,
)
from app.puertos.repositorios import RepositorioInmuebles

TIPOS = {t.value for t in TipoInmueble}
PRECIO_TOPE = 100_000_000


def _precio(valor) -> Optional[int]:
    try:
        valor = int(valor)
    except (TypeError, ValueError):
        return None
    return valor if 0 < valor <= PRECIO_TOPE else None


def _texto(valor, largo: int) -> Optional[str]:
    if not isinstance(valor, str):
        return None
    return valor.strip()[:largo] or None


def _sanear(r: BusquedaInterpretada) -> BusquedaInterpretada:
    minimo, maximo = _precio(r.precio_min), _precio(r.precio_max)
    if minimo and maximo and minimo > maximo:
        minimo, maximo = maximo, minimo
    return BusquedaInterpretada(
        tipo=r.tipo if r.tipo in TIPOS else None,
        precio_min=minimo, precio_max=maximo,
        barrio=_texto(r.barrio, 120),
        wifi=True if r.wifi is True else None,          # el filtro es "solo con wifi"; False no filtra
        mascotas=True if r.mascotas is True else None,
        texto=_texto(r.texto, 60),
        fuente=r.fuente,
    )


class InterpretarBusqueda:
    def __init__(self, asistente: AsistenteIA, repo: RepositorioInmuebles):
        self.asistente, self.repo = asistente, repo

    def ejecutar(self, texto: str) -> BusquedaInterpretada:
        texto = (texto or "").strip()
        if len(texto) < 3:
            raise ErrorDominio("Escribe qué estás buscando, por ejemplo: habitación en Chapinero con wifi")
        return _sanear(self.asistente.interpretar_busqueda(texto[:300], self.repo.barrios()))


class RedactarDescripcion:
    def __init__(self, asistente: AsistenteIA):
        self.asistente = asistente

    def ejecutar(self, usuario: Usuario, datos: DatosParaDescripcion) -> DescripcionGenerada:
        if not usuario.es_arrendador:
            raise NoAutorizado("Solo un arrendador puede generar descripciones")
        if datos.tipo not in TIPOS:
            raise ErrorDominio("Elige el tipo de inmueble")
        if not 0 < datos.precio <= PRECIO_TOPE:
            raise ErrorDominio("Escribe un precio válido")
        r = self.asistente.redactar_descripcion(datos)
        return DescripcionGenerada(titulo=r.titulo.strip()[:160], descripcion=r.descripcion.strip()[:5000],
                                   fuente=r.fuente)
