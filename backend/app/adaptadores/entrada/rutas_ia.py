"""Adaptador de entrada: endpoints del asistente con IA."""
from typing import Annotated, List, Optional

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field

from app.aplicacion.ia import InterpretarBusqueda, RedactarDescripcion
from app.dominio.inmueble import TipoInmueble
from app.dominio.usuario import Usuario
from app.infraestructura.config import obtener_config
from app.infraestructura.dependencias import asistente_ia, repo_inmuebles, usuario_actual
from app.puertos.asistente_ia import DatosParaDescripcion

from .esquemas import EspecificacionesEsquema

router = APIRouter(prefix="/ia", tags=["Asistente IA"])


class BusquedaIAEntrada(BaseModel):
    texto: str = Field(min_length=1, max_length=300, examples=["habitación en Chapinero con wifi por menos de 900 mil"])


class BusquedaIASalida(BaseModel):
    tipo: Optional[TipoInmueble]
    precio_min: Optional[int]
    precio_max: Optional[int]
    barrio: Optional[str]
    wifi: Optional[bool]
    mascotas: Optional[bool]
    texto: Optional[str]
    entendido: bool
    fuente: str


class DescripcionIAEntrada(BaseModel):
    tipo: TipoInmueble
    barrio: str = Field("", max_length=120)
    precio: int = Field(gt=0, le=100_000_000)
    especificaciones: EspecificacionesEsquema = EspecificacionesEsquema()
    requisitos: List[Annotated[str, Field(max_length=300)]] = Field([], max_length=20)
    notas: str = Field("", max_length=1000, description="Lo que el arrendador quiere destacar, con sus palabras")


class DescripcionIASalida(BaseModel):
    titulo: str
    descripcion: str
    fuente: str


@router.get("/estado")
def estado(asistente=Depends(asistente_ia)):
    """Qué proveedor responde: "gemini" (con GEMINI_API_KEY) o "reglas" (sin clave)."""
    return {"proveedor": asistente.proveedor,
            "modelo": obtener_config().gemini_modelo if asistente.proveedor == "gemini" else None}


@router.post("/busqueda", response_model=BusquedaIASalida)
def interpretar_busqueda(datos: BusquedaIAEntrada, asistente=Depends(asistente_ia), repo=Depends(repo_inmuebles)):
    """Opción A: convierte una frase en filtros. Luego el cliente llama a GET /inmuebles con esos filtros."""
    r = InterpretarBusqueda(asistente, repo).ejecutar(datos.texto)
    return BusquedaIASalida(tipo=r.tipo, precio_min=r.precio_min, precio_max=r.precio_max, barrio=r.barrio,
                            wifi=r.wifi, mascotas=r.mascotas, texto=r.texto, entendido=r.entendio_algo(),
                            fuente=r.fuente)


@router.post("/descripcion", response_model=DescripcionIASalida)
def redactar_descripcion(datos: DescripcionIAEntrada, yo: Usuario = Depends(usuario_actual),
                         asistente=Depends(asistente_ia)):
    """Opción B: sugiere título y descripción para publicar. El arrendador la revisa y la puede editar."""
    e = datos.especificaciones
    r = RedactarDescripcion(asistente).ejecutar(yo, DatosParaDescripcion(
        tipo=datos.tipo.value, barrio=datos.barrio, precio=datos.precio, habitaciones=e.habitaciones, banos=e.banos,
        cocina=e.cocina, estacionamiento=e.estacionamiento, mascotas=e.mascotas, wifi=e.wifi,
        servicios_incluidos=e.servicios_incluidos, requisitos=datos.requisitos, notas=datos.notas,
    ))
    return DescripcionIASalida(titulo=r.titulo, descripcion=r.descripcion, fuente=r.fuente)
