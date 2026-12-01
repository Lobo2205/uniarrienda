"""Adaptador de entrada: endpoints del administrador (/admin/...). Todos exigen rol administrador."""
from dataclasses import asdict
from typing import List, Optional

from fastapi import APIRouter, Depends, Query, Response, status

from app.aplicacion.administracion import (
    ConsultarPanelAdmin, CrearAdministrador, DatosAdministrador, EliminarInmuebleAdmin, EliminarUsuario,
    SuspenderInmueble,
)
from app.dominio.inmueble import EstadoInmueble
from app.dominio.usuario import Rol, Usuario
from app.infraestructura.dependencias import hasher, repo_admin, repo_inmuebles, repo_usuarios, usuario_actual

from .esquemas import (
    AdministradorEntrada, EstadisticasSalida, InmuebleAdminSalida, InmuebleSalida, PagoAdminSalida,
    ReservaAdminSalida, SolicitudAdminSalida, SuspensionEntrada, UsuarioAdminSalida, UsuarioSalida,
)

router = APIRouter(prefix="/admin", tags=["Administrador"])

# Paginación de todas las listas: el total va en el encabezado X-Total-Count
LIMITE = Query(100, ge=1, le=500, description="Filas por página (máximo 500)")
DESDE = Query(0, ge=0, description="Cuántas filas saltar")


def _pagina(respuesta: Response, pagina):
    respuesta.headers["X-Total-Count"] = str(pagina.total)
    return [asdict(f) for f in pagina.elementos]


@router.get("/estadisticas", response_model=EstadisticasSalida)
def estadisticas(yo: Usuario = Depends(usuario_actual), repo=Depends(repo_admin)):
    return asdict(ConsultarPanelAdmin(repo).estadisticas(yo))


# ---------- Usuarios ----------
@router.get("/usuarios", response_model=List[UsuarioAdminSalida])
def usuarios(respuesta: Response, rol: Optional[Rol] = None, texto: Optional[str] = None,
             limite: int = LIMITE, desplazamiento: int = DESDE,
             yo: Usuario = Depends(usuario_actual), repo=Depends(repo_admin)):
    return _pagina(respuesta, ConsultarPanelAdmin(repo).usuarios(yo, rol, texto, limite, desplazamiento))


@router.post("/administradores", response_model=UsuarioSalida, status_code=status.HTTP_201_CREATED)
def crear_administrador(datos: AdministradorEntrada, yo: Usuario = Depends(usuario_actual),
                        repo=Depends(repo_usuarios), h=Depends(hasher)):
    nuevo = CrearAdministrador(repo, h).ejecutar(yo, DatosAdministrador(**datos.model_dump()))
    return UsuarioSalida.desde(nuevo)


@router.delete("/usuarios/{id_usuario}", status_code=status.HTTP_204_NO_CONTENT)
def eliminar_usuario(id_usuario: int, yo: Usuario = Depends(usuario_actual),
                     repo=Depends(repo_admin), repo_u=Depends(repo_usuarios)):
    EliminarUsuario(repo, repo_u).ejecutar(yo, id_usuario)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------- Inmuebles ----------
@router.get("/inmuebles", response_model=List[InmuebleAdminSalida])
def inmuebles(respuesta: Response, estado: Optional[EstadoInmueble] = None, texto: Optional[str] = None,
              limite: int = LIMITE, desplazamiento: int = DESDE,
              yo: Usuario = Depends(usuario_actual), repo=Depends(repo_admin)):
    return _pagina(respuesta, ConsultarPanelAdmin(repo).inmuebles(yo, estado, texto, limite, desplazamiento))


@router.patch("/inmuebles/{id_inmueble}/suspension", response_model=InmuebleSalida)
def suspender_inmueble(id_inmueble: int, datos: SuspensionEntrada, yo: Usuario = Depends(usuario_actual),
                       repo_i=Depends(repo_inmuebles), repo=Depends(repo_admin)):
    """suspendido=true lo desactiva (sale de la búsqueda); false lo vuelve a publicar."""
    return InmuebleSalida.desde(SuspenderInmueble(repo_i, repo).ejecutar(yo, id_inmueble, datos.suspendido))


@router.delete("/inmuebles/{id_inmueble}", status_code=status.HTTP_204_NO_CONTENT)
def eliminar_inmueble(id_inmueble: int, yo: Usuario = Depends(usuario_actual),
                      repo_i=Depends(repo_inmuebles), repo=Depends(repo_admin)):
    EliminarInmuebleAdmin(repo_i, repo).ejecutar(yo, id_inmueble)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


# ---------- Solicitudes, reservas y pagos (solo lectura) ----------
@router.get("/solicitudes", response_model=List[SolicitudAdminSalida])
def solicitudes(respuesta: Response, estado: Optional[str] = None, limite: int = LIMITE, desplazamiento: int = DESDE,
                yo: Usuario = Depends(usuario_actual), repo=Depends(repo_admin)):
    return _pagina(respuesta, ConsultarPanelAdmin(repo).solicitudes(yo, estado, limite, desplazamiento))


@router.get("/reservas", response_model=List[ReservaAdminSalida])
def reservas(respuesta: Response, estado: Optional[str] = None, limite: int = LIMITE, desplazamiento: int = DESDE,
             yo: Usuario = Depends(usuario_actual), repo=Depends(repo_admin)):
    return _pagina(respuesta, ConsultarPanelAdmin(repo).reservas(yo, estado, limite, desplazamiento))


@router.get("/pagos", response_model=List[PagoAdminSalida])
def pagos(respuesta: Response, estado: Optional[str] = None, limite: int = LIMITE, desplazamiento: int = DESDE,
          yo: Usuario = Depends(usuario_actual), repo=Depends(repo_admin)):
    return _pagina(respuesta, ConsultarPanelAdmin(repo).pagos(yo, estado, limite, desplazamiento))
