"""Puertos de salida: lo que el negocio necesita guardar y consultar.

Son contratos (clases abstractas). Los adaptadores de salida los implementan con PostgreSQL.
"""
from abc import ABC, abstractmethod
from dataclasses import dataclass
from typing import Dict, Generic, Iterable, List, Optional, TypeVar

from app.dominio.inmueble import Inmueble, TipoInmueble
from app.dominio.solicitud import Pago, Reserva, Solicitud
from app.dominio.usuario import Usuario

T = TypeVar("T")


@dataclass
class Pagina(Generic[T]):
    """Una parte de un listado: los elementos pedidos y cuántos hay en total."""
    elementos: List[T]
    total: int


class RepositorioUsuarios(ABC):
    @abstractmethod
    def guardar(self, usuario: Usuario) -> Usuario: ...

    @abstractmethod
    def buscar_por_correo(self, correo: str) -> Optional[Usuario]: ...

    @abstractmethod
    def buscar_por_id(self, id_usuario: int) -> Optional[Usuario]: ...

    @abstractmethod
    def buscar_varios(self, ids: Iterable[int]) -> Dict[int, Usuario]:
        """Varios usuarios en una sola consulta (evita una consulta por cada fila de un listado)."""


@dataclass
class FiltrosInmueble:
    texto: Optional[str] = None
    tipo: Optional[TipoInmueble] = None
    precio_min: Optional[int] = None
    precio_max: Optional[int] = None
    barrio: Optional[str] = None
    wifi: Optional[bool] = None
    mascotas: Optional[bool] = None
    solo_disponibles: bool = True
    limite: int = 50           # paginación: cuántos resultados por página
    desplazamiento: int = 0    # paginación: cuántos saltar


class RepositorioInmuebles(ABC):
    @abstractmethod
    def guardar(self, inmueble: Inmueble) -> Inmueble: ...

    @abstractmethod
    def buscar_por_id(self, id_inmueble: int) -> Optional[Inmueble]: ...

    @abstractmethod
    def buscar(self, filtros: FiltrosInmueble) -> Pagina[Inmueble]: ...

    @abstractmethod
    def buscar_varios(self, ids: Iterable[int]) -> Dict[int, Inmueble]:
        """Varios inmuebles en una sola consulta."""

    @abstractmethod
    def listar_de_arrendador(self, arrendador_id: int) -> List[Inmueble]: ...

    @abstractmethod
    def barrios(self) -> List[str]:
        """Barrios distintos de los inmuebles publicados (los usa el asistente de IA)."""


class RepositorioSolicitudes(ABC):
    @abstractmethod
    def guardar(self, solicitud: Solicitud) -> Solicitud: ...

    @abstractmethod
    def buscar_por_id(self, id_solicitud: int) -> Optional[Solicitud]: ...

    @abstractmethod
    def listar_del_estudiante(self, estudiante_id: int) -> List[Solicitud]: ...

    @abstractmethod
    def listar_del_arrendador(self, arrendador_id: int) -> List[Solicitud]: ...

    @abstractmethod
    def hay_solicitud_activa(self, estudiante_id: int, inmueble_id: int) -> bool:
        """True si el estudiante ya tiene una solicitud pendiente o aprobada para ese inmueble."""


class RepositorioReservas(ABC):
    @abstractmethod
    def guardar(self, reserva: Reserva) -> Reserva: ...

    @abstractmethod
    def buscar_por_id(self, id_reserva: int) -> Optional[Reserva]: ...

    @abstractmethod
    def buscar_por_solicitud(self, id_solicitud: int) -> Optional[Reserva]: ...

    @abstractmethod
    def buscar_por_solicitudes(self, ids_solicitud: Iterable[int]) -> Dict[int, Reserva]:
        """Reservas de varias solicitudes en una sola consulta, indexadas por id de solicitud."""

    @abstractmethod
    def hay_reserva_vigente(self, inmueble_id: int) -> bool:
        """True si el inmueble ya tiene una reserva activa o confirmada."""


class RepositorioPagos(ABC):
    @abstractmethod
    def guardar(self, pago: Pago) -> Pago: ...

    @abstractmethod
    def buscar_por_reserva(self, id_reserva: int) -> Optional[Pago]: ...

    @abstractmethod
    def buscar_por_referencia(self, referencia: str) -> Optional[Pago]: ...
