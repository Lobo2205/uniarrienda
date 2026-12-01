"""Adaptador de salida: implementa RepositorioAdministracion con SQL (consultas con JOIN)."""
from typing import List, Optional

from sqlalchemy import delete, func, or_, select, update
from sqlalchemy.orm import Session, aliased

from app.dominio.inmueble import EstadoInmueble
from app.puertos.repositorios import Pagina
from app.puertos.administracion import (
    Estadisticas, FilaInmueble, FilaPago, FilaReserva, FilaSolicitud, FilaUsuario, RepositorioAdministracion,
)

from .modelos_orm import (
    FotografiaORM, InmuebleORM, PagoORM, ReservaORM, SolicitudORM, UbicacionORM, UsuarioORM,
)

_VIGENTES = ("activa", "confirmada")


class RepositorioAdministracionSQL(RepositorioAdministracion):
    def __init__(self, sesion: Session):
        self.s = sesion

    def _contar(self, consulta) -> int:
        return int(self.s.scalar(consulta) or 0)

    def _pagina(self, q, limite: int, desplazamiento: int, fila):
        """Ejecuta una consulta paginada y devuelve la página con el total."""
        total = self._contar(select(func.count()).select_from(q.order_by(None).subquery()))
        filas = self.s.execute(q.limit(limite).offset(desplazamiento)).all()
        return Pagina([fila(x) for x in filas], total)

    # ------------------------------------------------------------------ consultas
    def estadisticas(self) -> Estadisticas:
        u, i, so, r, p = UsuarioORM, InmuebleORM, SolicitudORM, ReservaORM, PagoORM
        c = self._contar
        vivos = i.estado != EstadoInmueble.ELIMINADO.value
        return Estadisticas(
            usuarios=c(select(func.count()).select_from(u)),
            estudiantes=c(select(func.count()).where(u.rol == "estudiante")),
            arrendadores=c(select(func.count()).where(u.rol == "arrendador")),
            administradores=c(select(func.count()).where(u.rol == "administrador")),
            inmuebles=c(select(func.count()).select_from(i).where(vivos)),
            inmuebles_disponibles=c(select(func.count()).where(
                i.estado == EstadoInmueble.PUBLICADO.value, i.disponibilidad.is_(True))),
            inmuebles_suspendidos=c(select(func.count()).where(i.estado == EstadoInmueble.SUSPENDIDO.value)),
            solicitudes=c(select(func.count()).select_from(so)),
            solicitudes_pendientes=c(select(func.count()).where(so.estado == "pendiente")),
            reservas=c(select(func.count()).select_from(r)),
            reservas_confirmadas=c(select(func.count()).where(r.estado == "confirmada")),
            pagos_aprobados=c(select(func.count()).where(p.estado == "aprobado")),
            ingresos=c(select(func.coalesce(func.sum(p.monto), 0)).where(p.estado == "aprobado")),
        )

    def usuarios(self, rol: Optional[str] = None, texto: Optional[str] = None,
                 limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaUsuario]:
        n_inm = (select(func.count()).where(InmuebleORM.arrendador_id == UsuarioORM.id_usuario,
                                            InmuebleORM.estado != EstadoInmueble.ELIMINADO.value)
                 .correlate(UsuarioORM).scalar_subquery())
        n_sol = (select(func.count()).where(SolicitudORM.estudiante_id == UsuarioORM.id_usuario)
                 .correlate(UsuarioORM).scalar_subquery())
        q = select(UsuarioORM, n_inm, n_sol).order_by(UsuarioORM.id_usuario)
        if rol:
            q = q.where(UsuarioORM.rol == rol)
        if texto and texto.strip():
            t = f"%{texto.strip().lower()}%"
            q = q.where(or_(func.lower(UsuarioORM.nombre).like(t), func.lower(UsuarioORM.correo).like(t)))
        return self._pagina(q, limite, desplazamiento, lambda x: FilaUsuario(
            x[0].id_usuario, x[0].nombre, x[0].correo, x[0].telefono, x[0].rol, x[0].universidad, x[1] or 0, x[2] or 0))

    def inmuebles(self, estado: Optional[str] = None, texto: Optional[str] = None,
                  limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaInmueble]:
        portada = (select(FotografiaORM.url).where(FotografiaORM.inmueble_id == InmuebleORM.id_inmueble)
                   .order_by(FotografiaORM.id_fotografia).limit(1).correlate(InmuebleORM).scalar_subquery())
        q = (select(InmuebleORM.id_inmueble, InmuebleORM.titulo, InmuebleORM.precio, InmuebleORM.tipo,
                    UbicacionORM.barrio, InmuebleORM.disponibilidad, InmuebleORM.estado,
                    InmuebleORM.fecha_publicacion, InmuebleORM.arrendador_id, UsuarioORM.nombre, portada)
             .join(UbicacionORM, UbicacionORM.inmueble_id == InmuebleORM.id_inmueble)
             .join(UsuarioORM, UsuarioORM.id_usuario == InmuebleORM.arrendador_id)
             .order_by(InmuebleORM.id_inmueble.desc()))
        if estado:
            q = q.where(InmuebleORM.estado == estado)
        else:
            q = q.where(InmuebleORM.estado != EstadoInmueble.ELIMINADO.value)
        if texto and texto.strip():
            t = f"%{texto.strip().lower()}%"
            q = q.where(or_(func.lower(InmuebleORM.titulo).like(t), func.lower(UbicacionORM.barrio).like(t)))
        return self._pagina(q, limite, desplazamiento, lambda x: FilaInmueble(*x))

    def solicitudes(self, estado: Optional[str] = None, limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaSolicitud]:
        est, arr = aliased(UsuarioORM), aliased(UsuarioORM)
        q = (select(SolicitudORM.id_solicitud, SolicitudORM.estado, SolicitudORM.fecha_solicitud,
                    InmuebleORM.id_inmueble, InmuebleORM.titulo, est.id_usuario, est.nombre, arr.nombre)
             .join(InmuebleORM, InmuebleORM.id_inmueble == SolicitudORM.inmueble_id)
             .join(est, est.id_usuario == SolicitudORM.estudiante_id)
             .join(arr, arr.id_usuario == InmuebleORM.arrendador_id)
             .order_by(SolicitudORM.id_solicitud.desc()))
        if estado:
            q = q.where(SolicitudORM.estado == estado)
        return self._pagina(q, limite, desplazamiento, lambda x: FilaSolicitud(*x))

    def reservas(self, estado: Optional[str] = None, limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaReserva]:
        est, arr = aliased(UsuarioORM), aliased(UsuarioORM)
        q = (select(ReservaORM.id_reserva, ReservaORM.solicitud_id, ReservaORM.estado, ReservaORM.fecha_inicio,
                    ReservaORM.monto, InmuebleORM.titulo, est.nombre, arr.nombre, PagoORM.estado)
             .join(InmuebleORM, InmuebleORM.id_inmueble == ReservaORM.inmueble_id)
             .join(est, est.id_usuario == ReservaORM.estudiante_id)
             .join(arr, arr.id_usuario == ReservaORM.arrendador_id)
             .outerjoin(PagoORM, PagoORM.reserva_id == ReservaORM.id_reserva)
             .order_by(ReservaORM.id_reserva.desc()))
        if estado:
            q = q.where(ReservaORM.estado == estado)
        return self._pagina(q, limite, desplazamiento, lambda x: FilaReserva(*x))

    def pagos(self, estado: Optional[str] = None, limite: int = 100, desplazamiento: int = 0) -> Pagina[FilaPago]:
        est, arr = aliased(UsuarioORM), aliased(UsuarioORM)
        q = (select(PagoORM.id_pago, PagoORM.reserva_id, PagoORM.monto, PagoORM.pasarela, PagoORM.referencia,
                    PagoORM.estado, PagoORM.fecha_pago, InmuebleORM.titulo, est.nombre, arr.nombre)
             .join(ReservaORM, ReservaORM.id_reserva == PagoORM.reserva_id)
             .join(InmuebleORM, InmuebleORM.id_inmueble == ReservaORM.inmueble_id)
             .join(est, est.id_usuario == ReservaORM.estudiante_id)
             .join(arr, arr.id_usuario == ReservaORM.arrendador_id)
             .order_by(PagoORM.id_pago.desc()))
        if estado:
            q = q.where(PagoORM.estado == estado)
        return self._pagina(q, limite, desplazamiento, lambda x: FilaPago(*x))

    # ------------------------------------------------------------------ reglas
    def _ids_inmuebles_de(self, id_usuario: int) -> List[int]:
        return list(self.s.scalars(select(InmuebleORM.id_inmueble).where(InmuebleORM.arrendador_id == id_usuario)))

    def reservas_vigentes_de_usuario(self, id_usuario: int) -> int:
        inm = self._ids_inmuebles_de(id_usuario)
        return self._contar(select(func.count()).select_from(ReservaORM).where(
            ReservaORM.estado.in_(_VIGENTES),
            or_(ReservaORM.estudiante_id == id_usuario, ReservaORM.arrendador_id == id_usuario,
                ReservaORM.inmueble_id.in_(inm or [-1]))))

    def reservas_vigentes_de_inmueble(self, id_inmueble: int) -> int:
        return self._contar(select(func.count()).select_from(ReservaORM).where(
            ReservaORM.inmueble_id == id_inmueble, ReservaORM.estado.in_(_VIGENTES)))

    def eliminar_usuario(self, id_usuario: int) -> None:
        inm = self._ids_inmuebles_de(id_usuario) or [-1]
        reservas = list(self.s.scalars(select(ReservaORM.id_reserva).where(or_(
            ReservaORM.estudiante_id == id_usuario, ReservaORM.arrendador_id == id_usuario,
            ReservaORM.inmueble_id.in_(inm))))) or [-1]
        # El orden importa por las llaves foráneas: pagos → reservas → solicitudes → inmuebles → usuario.
        self.s.execute(delete(PagoORM).where(PagoORM.reserva_id.in_(reservas)))
        self.s.execute(delete(ReservaORM).where(ReservaORM.id_reserva.in_(reservas)))
        self.s.execute(delete(SolicitudORM).where(or_(
            SolicitudORM.estudiante_id == id_usuario, SolicitudORM.inmueble_id.in_(inm))))
        for fila in self.s.scalars(select(InmuebleORM).where(InmuebleORM.arrendador_id == id_usuario)):
            self.s.delete(fila)  # el ORM borra ubicación, fotos y requisitos en cascada
        self.s.flush()
        self.s.execute(delete(UsuarioORM).where(UsuarioORM.id_usuario == id_usuario))
        self.s.commit()

    def rechazar_pendientes_de_inmueble(self, id_inmueble: int) -> int:
        r = self.s.execute(update(SolicitudORM)
                           .where(SolicitudORM.inmueble_id == id_inmueble, SolicitudORM.estado == "pendiente")
                           .values(estado="rechazada"))
        self.s.commit()
        return r.rowcount or 0
