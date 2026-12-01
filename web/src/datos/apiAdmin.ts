import {
  estadisticasDesde, inmuebleAdminDesde, pagoAdminDesde, reservaAdminDesde, solicitudAdminDesde, usuarioAdminDesde,
  usuarioDesde, type EstadoInmueble, type Estadisticas, type InmuebleAdmin, type NuevoAdministrador, type PagoAdmin,
  type Pagina, type ReservaAdmin, type Rol, type SolicitudAdmin, type Usuario, type UsuarioAdmin,
} from '../dominio/modelos';
import type { RepositorioAdmin } from '../dominio/puertos';
import type { ClienteApi } from './clienteApi';

/* eslint-disable @typescript-eslint/no-explicit-any */

/** Solo agrega a la consulta los filtros que tienen valor. */
function query(valores: Record<string, string | null | undefined>): Record<string, string> {
  const q: Record<string, string> = {};
  for (const [k, v] of Object.entries(valores)) if (v && v.trim()) q[k] = v.trim();
  return q;
}

const POR_PAGINA = 50;

/** Adaptador HTTP de RepositorioAdmin: endpoints /admin/... del backend. */
export class ApiAdmin implements RepositorioAdmin {
  constructor(private readonly api: ClienteApi) {}

  async estadisticas(): Promise<Estadisticas> {
    return estadisticasDesde(await this.api.get('/admin/estadisticas'));
  }

  /** Pide una página de una lista del admin y convierte cada fila. */
  private async pagina<T>(ruta: string, filtros: Record<string, string | null | undefined>, desde: number,
    convertir: (j: any) => T): Promise<Pagina<T>> {
    const { datos, total } = await this.api.getPagina<any>(ruta, {
      ...query(filtros), limite: String(POR_PAGINA), desplazamiento: String(desde),
    });
    return { elementos: datos.map(convertir), total };
  }

  usuarios(filtro: { rol?: Rol | null; texto?: string } = {}, desde = 0): Promise<Pagina<UsuarioAdmin>> {
    return this.pagina('/admin/usuarios', { rol: filtro.rol, texto: filtro.texto }, desde, usuarioAdminDesde);
  }

  async eliminarUsuario(id: number): Promise<void> {
    await this.api.delete(`/admin/usuarios/${id}`);
  }

  async crearAdministrador(d: NuevoAdministrador): Promise<Usuario> {
    return usuarioDesde(await this.api.post('/admin/administradores', {
      nombre: d.nombre.trim(), correo: d.correo.trim(), contrasena: d.contrasena, telefono: d.telefono.trim(),
    }));
  }

  inmuebles(filtro: { estado?: EstadoInmueble | null; texto?: string } = {}, desde = 0): Promise<Pagina<InmuebleAdmin>> {
    return this.pagina('/admin/inmuebles', { estado: filtro.estado, texto: filtro.texto }, desde, inmuebleAdminDesde);
  }

  async suspenderInmueble(id: number, suspendido: boolean): Promise<void> {
    await this.api.patch(`/admin/inmuebles/${id}/suspension`, { suspendido });
  }

  async eliminarInmueble(id: number): Promise<void> {
    await this.api.delete(`/admin/inmuebles/${id}`);
  }

  solicitudes(estado?: string | null, desde = 0): Promise<Pagina<SolicitudAdmin>> {
    return this.pagina('/admin/solicitudes', { estado }, desde, solicitudAdminDesde);
  }

  reservas(estado?: string | null, desde = 0): Promise<Pagina<ReservaAdmin>> {
    return this.pagina('/admin/reservas', { estado }, desde, reservaAdminDesde);
  }

  pagos(estado?: string | null, desde = 0): Promise<Pagina<PagoAdmin>> {
    return this.pagina('/admin/pagos', { estado }, desde, pagoAdminDesde);
  }
}
