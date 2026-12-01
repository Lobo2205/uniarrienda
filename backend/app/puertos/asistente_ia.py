"""Puerto del asistente con inteligencia artificial.

El negocio pide dos cosas y no sabe quién las resuelve:
  A) entender una búsqueda escrita como se habla ("habitación en Chapinero con wifi por menos de 900 mil")
     y convertirla en filtros;
  B) redactar el título y la descripción de un inmueble a partir de sus datos.

Hay dos adaptadores: uno usa Google Gemini y otro usa reglas locales (funciona sin internet ni clave).
"""
from abc import ABC, abstractmethod
from dataclasses import dataclass, field
from typing import List, Optional


@dataclass
class BusquedaInterpretada:
    """Filtros que el asistente entendió. None = el usuario no dijo nada de ese filtro."""
    tipo: Optional[str] = None          # habitacion | apartamento | apartaestudio | casa
    precio_min: Optional[int] = None
    precio_max: Optional[int] = None
    barrio: Optional[str] = None
    wifi: Optional[bool] = None
    mascotas: Optional[bool] = None
    texto: Optional[str] = None         # palabra clave extra (ej. "amoblad")
    fuente: str = "reglas"              # quién lo resolvió: "gemini" o "reglas"

    def entendio_algo(self) -> bool:
        return any(v is not None for v in (self.tipo, self.precio_min, self.precio_max, self.barrio,
                                           self.wifi, self.mascotas, self.texto))


@dataclass
class DatosParaDescripcion:
    tipo: str
    barrio: str
    precio: int
    habitaciones: int = 1
    banos: int = 1
    cocina: bool = False
    estacionamiento: bool = False
    mascotas: bool = False
    wifi: bool = False
    servicios_incluidos: bool = False
    requisitos: List[str] = field(default_factory=list)
    notas: str = ""                     # lo que el arrendador escribió con sus palabras


@dataclass
class DescripcionGenerada:
    titulo: str
    descripcion: str
    fuente: str = "reglas"


class AsistenteIA(ABC):
    @property
    @abstractmethod
    def proveedor(self) -> str:
        """Nombre del proveedor para mostrarlo en pantalla ("gemini" o "reglas")."""

    @abstractmethod
    def interpretar_busqueda(self, texto: str, barrios_conocidos: List[str]) -> BusquedaInterpretada: ...

    @abstractmethod
    def redactar_descripcion(self, datos: DatosParaDescripcion) -> DescripcionGenerada: ...
