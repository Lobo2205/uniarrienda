import {
  filtrosAQuery, inmuebleDesde, nuevoInmuebleAJson, type Filtros, type Inmueble, type NuevoInmueble, type Pagina,
} from '../dominio/modelos';
import type { RepositorioInmuebles } from '../dominio/puertos';
import type { ClienteApi } from './clienteApi';

/* eslint-disable @typescript-eslint/no-explicit-any */

/** Resultados por página en la búsqueda (el backend permite hasta 100). */
const POR_PAGINA = 24;

/** Adaptador HTTP de RepositorioInmuebles: /inmuebles y /fotos. */
export class ApiInmuebles implements RepositorioInmuebles {
  constructor(private readonly api: ClienteApi) {}

  async buscar(filtros: Filtros, desde = 0): Promise<Pagina<Inmueble>> {
    const { datos, total } = await this.api.getPagina<any>('/inmuebles', {
      ...filtrosAQuery(filtros), limite: String(POR_PAGINA), desplazamiento: String(desde),
    });
    return { elementos: datos.map(inmuebleDesde), total };
  }

  async detalle(id: number): Promise<Inmueble> {
    return inmuebleDesde(await this.api.get(`/inmuebles/${id}`));
  }

  async mios(): Promise<Inmueble[]> {
    return (await this.api.get<any[]>('/inmuebles/mios')).map(inmuebleDesde);
  }

  async publicar(datos: NuevoInmueble): Promise<Inmueble> {
    return inmuebleDesde(await this.api.post('/inmuebles', nuevoInmuebleAJson(datos)));
  }

  async cambiarDisponibilidad(id: number, disponible: boolean): Promise<Inmueble> {
    return inmuebleDesde(await this.api.patch(`/inmuebles/${id}/disponibilidad`, { disponible }));
  }

  async eliminar(id: number): Promise<void> {
    await this.api.delete(`/inmuebles/${id}`);
  }

  async subirFoto(archivo: File): Promise<string> {
    return (await this.api.subirArchivo<{ url: string }>('/fotos', archivo)).url;
  }
}
