"""Puerto de salida del administrador.

Las pantallas de admin necesitan vistas que cruzan varias tablas (por ejemplo, una
reserva con el nombre del estudiante, el título del inmueble y el estado del pago).
En vez de cargar entidades una por una, este puerto entrega "filas de consulta"
ya armadas (modelo de lectura). También incluye las dos operaciones de limpieza
que tocan varios agregados a la vez: borrar un usuario con todo lo suyo y
rechazar las solicitudes pendientes de un inmueble.
"""
from abc import ABC, abstractmethod
from dataclasses import dataclass
from datetime import datetime
from typing import List, Optional

from app.puertos.repositorios import Pagina


@dataclass
class Estadisticas:
    usuarios: int
    estudiantes: int
    arrendadores: int
    administradores: int
    inmuebles: int              # publicados + suspendidos (sin eliminados)
    inmuebles_disponibles: int
    inmuebles_suspendidos: int
    solicitudes: int
    solicitudes_pendientes: int
    reservas: int
    reservas_confirmadas: int
    pagos_aprobados: int
    ingresos: int               # suma de pagos aprobados, en COP


@dataclass
class FilaUsuario:
    id_usuario: int
    nombre: str
    correo: str
    telefono: str
    rol: str
    universidad: Optional[str]
    inmuebles: int      # publicados por él (si es arrendador)
    solicitudes: int    # enviadas por él (si es estudiante)


@dataclass
class FilaInmueble:
    id_inmueble: int
    titulo: str
    precio: int
    tipo: str
    barrio: str
    disponibilidad: bool
    estado: str
    fecha_publicacion: datetime
    arrendador_id: int
    arrendador_nombre: str
    foto: Optional[str]


@dataclass
class FilaSolicitud:
    id_solicitud: int
    estado: str
    fecha_solicitud: datetime
    inmueble_id: int
    inmueble_titulo: str
    estudiante_id: int
    estudiante_nombre: str
    arrendador_nombre: str


@dataclass
class FilaReserva:
    id_reserva: int
    solicitud_id: int
    estado: str
    fecha_inicio: datetime
    monto: int
    inmueble_titulo: str
    estudiante_nombre: str
    arrendador_nombre: str
    pago_estado: Optional[str]


@dataclass
class FilaPago:
    id_pago: int
    reserva_id: int
    monto: int
    pasarela: str
    referencia: Optional[str]
    estado: str
    fecha_pago: Optional[datetime]
    inmueble_titulo: str
    estudiante_nombre: str
    arrendador_nombre: str


class RepositorioAdministracion(ABC):
    # ---- Consultas ----
    @abstractmethod
    def estadisticas(self) -> Estadisticas: ...

    @abstractmethod
    def usuarios(self, rol: Optional[str] = None, texto: Optional[str] = None,
                 limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaUsuario]: ...

    @abstractmethod
    def inmuebles(self, estado: Optional[str] = None, texto: Optional[str] = None,
                  limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaInmueble]: ...

    @abstractmethod
    def solicitudes(self, estado: Optional[str] = None, limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaSolicitud]: ...

    @abstractmethod
    def reservas(self, estado: Optional[str] = None, limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaReserva]: ...

    @abstractmethod
    def pagos(self, estado: Optional[str] = None, limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaPago]: ...

    # ---- Reglas que cruzan agregados ----
    @abstractmethod
    def reservas_vigentes_de_usuario(self, id_usuario: int) -> int:
        """Reservas activas o confirmadas donde participa (como estudiante, arrendador o dueño del inmueble)."""

    @abstractmethod
    def reservas_vigentes_de_inmueble(self, id_inmueble: int) -> int: ...

    @abstractmethod
    def eliminar_usuario(self, id_usuario: int) -> None:
        """Borra al usuario con sus inmuebles, solicitudes, reservas y pagos (ya sin vigencia)."""

    @abstractmethod
    def rechazar_pendientes_de_inmueble(self, id_inmueble: int) -> int: ...
