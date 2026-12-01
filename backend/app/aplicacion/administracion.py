"""Casos de uso del Administrador.

Todos empiezan verificando que quien llama tiene rol administrador.
"""
from dataclasses import dataclass
from typing import List, Optional

from app.dominio.errores import Conflicto, ErrorDominio, NoAutorizado, NoEncontrado
from app.dominio.inmueble import EstadoInmueble, Inmueble
from app.dominio.usuario import Rol, Usuario
from app.puertos.administracion import (
    Estadisticas, FilaInmueble, FilaPago, FilaReserva, FilaSolicitud, FilaUsuario, RepositorioAdministracion,
)
from app.puertos.repositorios import Pagina, RepositorioInmuebles, RepositorioUsuarios
from app.puertos.servicios import HasherContrasenas


def verificar_admin(usuario: Usuario) -> None:
    if not usuario.es_administrador:
        raise NoAutorizado("Solo un administrador puede hacer esto")


class ConsultarPanelAdmin:
    """Estadísticas y listados de todo el sistema."""

    def __init__(self, repo: RepositorioAdministracion):
        self.repo = repo

    def estadisticas(self, admin: Usuario) -> Estadisticas:
        verificar_admin(admin)
        return self.repo.estadisticas()

    def usuarios(self, admin: Usuario, rol: Optional[Rol] = None, texto: Optional[str] = None,
                 limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaUsuario]:
        verificar_admin(admin)
        return self.repo.usuarios(rol.value if rol else None, texto, limite, desplazamiento)

    def inmuebles(self, admin: Usuario, estado: Optional[EstadoInmueble] = None, texto: Optional[str] = None,
                  limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaInmueble]:
        verificar_admin(admin)
        return self.repo.inmuebles(estado.value if estado else None, texto, limite, desplazamiento)

    def solicitudes(self, admin: Usuario, estado: Optional[str] = None,
                    limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaSolicitud]:
        verificar_admin(admin)
        return self.repo.solicitudes(estado, limite, desplazamiento)

    def reservas(self, admin: Usuario, estado: Optional[str] = None,
                 limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaReserva]:
        verificar_admin(admin)
        return self.repo.reservas(estado, limite, desplazamiento)

    def pagos(self, admin: Usuario, estado: Optional[str] = None,
              limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaPago]:
        verificar_admin(admin)
        return self.repo.pagos(estado, limite, desplazamiento)


class EliminarUsuario:
    """Borra un usuario con todo lo suyo. No se permite si tiene reservas vigentes."""

    def __init__(self, repo_admin: RepositorioAdministracion, repo_usuarios: RepositorioUsuarios):
        self.repo_admin, self.repo_usuarios = repo_admin, repo_usuarios

    def ejecutar(self, admin: Usuario, id_usuario: int) -> None:
        verificar_admin(admin)
        if id_usuario == admin.id_usuario:
            raise ErrorDominio("No puedes eliminar tu propia cuenta de administrador")
        if not self.repo_usuarios.buscar_por_id(id_usuario):
            raise NoEncontrado("El usuario no existe")
        vigentes = self.repo_admin.reservas_vigentes_de_usuario(id_usuario)
        if vigentes:
            raise Conflicto(f"El usuario tiene {vigentes} reserva(s) activa(s) o confirmada(s). "
                            "No se puede eliminar para no perder el registro de pagos.")
        self.repo_admin.eliminar_usuario(id_usuario)


class _AccionInmueble:
    def __init__(self, repo_inmuebles: RepositorioInmuebles, repo_admin: RepositorioAdministracion):
        self.repo, self.repo_admin = repo_inmuebles, repo_admin

    def _cargar(self, admin: Usuario, id_inmueble: int) -> Inmueble:
        verificar_admin(admin)
        inmueble = self.repo.buscar_por_id(id_inmueble)
        if not inmueble or inmueble.estado == EstadoInmueble.ELIMINADO:
            raise NoEncontrado("El inmueble no existe")
        return inmueble


class SuspenderInmueble(_AccionInmueble):
    """Desactivar (suspender) o reactivar una publicación."""

    def ejecutar(self, admin: Usuario, id_inmueble: int, suspendido: bool) -> Inmueble:
        inmueble = self._cargar(admin, id_inmueble)
        if suspendido:
            inmueble.suspender()
            guardado = self.repo.guardar(inmueble)
            self.repo_admin.rechazar_pendientes_de_inmueble(id_inmueble)
            return guardado
        inmueble.reactivar()
        return self.repo.guardar(inmueble)


class EliminarInmuebleAdmin(_AccionInmueble):
    """Borrado lógico. No se permite si hay una reserva activa o confirmada."""

    def ejecutar(self, admin: Usuario, id_inmueble: int) -> None:
        inmueble = self._cargar(admin, id_inmueble)
        vigentes = self.repo_admin.reservas_vigentes_de_inmueble(id_inmueble)
        if vigentes:
            raise Conflicto("El inmueble tiene una reserva activa o confirmada. No se puede eliminar.")
        inmueble.eliminar()
        self.repo.guardar(inmueble)
        self.repo_admin.rechazar_pendientes_de_inmueble(id_inmueble)


@dataclass
class DatosAdministrador:
    nombre: str
    correo: str
    contrasena: str
    telefono: str


class CrearAdministrador:
    """Un administrador crea a otro. `admin=None` solo lo usa la semilla para crear el primero."""

    def __init__(self, repo: RepositorioUsuarios, hasher: HasherContrasenas):
        self.repo, self.hasher = repo, hasher

    def ejecutar(self, admin: Optional[Usuario], datos: DatosAdministrador) -> Usuario:
        if admin is not None:
            verificar_admin(admin)
        if len(datos.contrasena) < 8:
            raise ErrorDominio("La contraseña debe tener al menos 8 caracteres")
        if self.repo.buscar_por_correo(datos.correo.strip().lower()):
            raise Conflicto("Ese correo ya está registrado")
        return self.repo.guardar(Usuario(
            nombre=datos.nombre, correo=datos.correo, contrasena_hash=self.hasher.cifrar(datos.contrasena),
            telefono=datos.telefono, rol=Rol.ADMINISTRADOR,
        ))
