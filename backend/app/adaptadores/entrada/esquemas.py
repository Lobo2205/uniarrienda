"""Formatos JSON de entrada y salida de la API (Pydantic). Traducen entre HTTP y el dominio."""
from datetime import datetime
from typing import Annotated, List, Optional

from pydantic import BaseModel, EmailStr, Field

from app.dominio.inmueble import Especificaciones, Fotografia, Inmueble, TipoInmueble
from app.dominio.usuario import Rol, Usuario


# ---------- Usuarios ----------
# Los límites de largo coinciden con las columnas de PostgreSQL (modelos_orm.py).
# Sin ellos, un texto largo llegaba a la base y respondía error 500 (hallazgo de las pruebas de carga).
class RegistroEntrada(BaseModel):
    nombre: str = Field(min_length=2, max_length=120)
    correo: EmailStr = Field(max_length=160)
    contrasena: str = Field(min_length=8, max_length=72)
    telefono: str = Field(min_length=7, max_length=30)
    rol: Rol
    universidad: Optional[str] = Field(None, max_length=160)
    captcha_token: Optional[str] = Field(None, max_length=2048)  # lo entrega el widget de Turnstile


class LoginEntrada(BaseModel):
    correo: EmailStr = Field(max_length=160)
    contrasena: str = Field(max_length=72)
    captcha_token: Optional[str] = Field(None, max_length=2048)


class PerfilEntrada(BaseModel):
    nombre: str = Field("", max_length=120)
    telefono: str = Field("", max_length=30)
    universidad: Optional[str] = Field(None, max_length=160)


class UsuarioSalida(BaseModel):
    id_usuario: int
    nombre: str
    correo: str
    telefono: str
    rol: Rol
    universidad: Optional[str]

    @classmethod
    def desde(cls, u: Usuario) -> "UsuarioSalida":
        return cls(id_usuario=u.id_usuario, nombre=u.nombre, correo=u.correo, telefono=u.telefono,
                   rol=u.rol, universidad=u.universidad)


class SesionSalida(BaseModel):
    token: str
    usuario: UsuarioSalida


# ---------- Inmuebles ----------
class FotografiaEsquema(BaseModel):
    url: str = Field(min_length=1, max_length=500)
    espacio: str = Field("general", max_length=60)


class EspecificacionesEsquema(BaseModel):
    habitaciones: int = Field(1, ge=0, le=20)
    banos: int = Field(1, ge=0, le=20)
    cocina: bool = False
    estacionamiento: bool = False
    mascotas: bool = False
    wifi: bool = False
    servicios_incluidos: bool = False


class InmuebleEntrada(BaseModel):
    titulo: str = Field(min_length=3, max_length=160)
    descripcion: str = Field("", max_length=5000)
    precio: int = Field(gt=0, le=100_000_000)          # hasta 100 millones COP al mes
    tipo: TipoInmueble
    direccion: str = Field(min_length=3, max_length=200)
    barrio: str = Field(min_length=2, max_length=120)
    latitud: Optional[float] = Field(None, ge=-90, le=90)
    longitud: Optional[float] = Field(None, ge=-180, le=180)
    especificaciones: EspecificacionesEsquema = EspecificacionesEsquema()
    fotografias: List[FotografiaEsquema] = Field(min_length=1, max_length=20)
    requisitos: List[Annotated[str, Field(min_length=1, max_length=300)]] = Field([], max_length=20)

    def a_datos(self):
        from app.aplicacion.inmuebles import DatosInmueble
        return DatosInmueble(
            titulo=self.titulo, descripcion=self.descripcion, precio=self.precio, tipo=self.tipo,
            direccion=self.direccion, barrio=self.barrio, latitud=self.latitud, longitud=self.longitud,
            especificaciones=Especificaciones(**self.especificaciones.model_dump()),
            fotografias=[Fotografia(f.url, f.espacio) for f in self.fotografias],
            requisitos=self.requisitos,
        )


class DisponibilidadEntrada(BaseModel):
    disponible: bool


class UbicacionSalida(BaseModel):
    direccion: str
    barrio: str
    latitud: Optional[float]
    longitud: Optional[float]


class InmuebleSalida(BaseModel):
    id_inmueble: int
    arrendador_id: int
    titulo: str
    descripcion: str
    precio: int
    tipo: TipoInmueble
    disponibilidad: bool
    estado: str
    fecha_publicacion: datetime
    ubicacion: UbicacionSalida
    especificaciones: EspecificacionesEsquema
    fotografias: List[FotografiaEsquema]
    requisitos: List[str]

    @classmethod
    def desde(cls, i: Inmueble) -> "InmuebleSalida":
        u, e = i.ubicacion, i.especificaciones
        return cls(
            id_inmueble=i.id_inmueble, arrendador_id=i.arrendador_id, titulo=i.titulo, descripcion=i.descripcion,
            precio=i.precio, tipo=i.tipo, disponibilidad=i.disponibilidad, estado=i.estado.value,
            fecha_publicacion=i.fecha_publicacion,
            ubicacion=UbicacionSalida(direccion=u.direccion, barrio=u.barrio, latitud=u.latitud, longitud=u.longitud),
            especificaciones=EspecificacionesEsquema(**e.__dict__),
            fotografias=[FotografiaEsquema(url=f.url, espacio=f.espacio) for f in i.fotografias],
            requisitos=[r.descripcion for r in i.requisitos],
        )


class ArrendadorPublico(BaseModel):
    """Perfil de anfitrión: nombre y teléfono del Usuario (Arrendador no tiene atributos propios)."""
    id_usuario: int
    nombre: str
    telefono: str


class InmuebleDetalleSalida(InmuebleSalida):
    arrendador: Optional[ArrendadorPublico] = None


# ---------- Administrador ----------
class AdministradorEntrada(BaseModel):
    nombre: str = Field(min_length=2, max_length=120)
    correo: EmailStr
    contrasena: str = Field(min_length=8, max_length=72)
    telefono: str = Field(min_length=7, max_length=30)


class SuspensionEntrada(BaseModel):
    suspendido: bool


class EstadisticasSalida(BaseModel):
    usuarios: int
    estudiantes: int
    arrendadores: int
    administradores: int
    inmuebles: int
    inmuebles_disponibles: int
    inmuebles_suspendidos: int
    solicitudes: int
    solicitudes_pendientes: int
    reservas: int
    reservas_confirmadas: int
    pagos_aprobados: int
    ingresos: int


class UsuarioAdminSalida(BaseModel):
    id_usuario: int
    nombre: str
    correo: str
    telefono: str
    rol: str
    universidad: Optional[str]
    inmuebles: int
    solicitudes: int


class InmuebleAdminSalida(BaseModel):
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


class SolicitudAdminSalida(BaseModel):
    id_solicitud: int
    estado: str
    fecha_solicitud: datetime
    inmueble_id: int
    inmueble_titulo: str
    estudiante_id: int
    estudiante_nombre: str
    arrendador_nombre: str


class ReservaAdminSalida(BaseModel):
    id_reserva: int
    solicitud_id: int
    estado: str
    fecha_inicio: datetime
    monto: int
    inmueble_titulo: str
    estudiante_nombre: str
    arrendador_nombre: str
    pago_estado: Optional[str]


class PagoAdminSalida(BaseModel):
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
