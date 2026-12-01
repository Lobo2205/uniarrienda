import {
  busquedaIADesde, datosDescripcionAJson, type BusquedaIA, type DescripcionIA, type NuevoInmueble,
} from '../dominio/modelos';
import type { AsistenteIA } from '../dominio/puertos';
import type { ClienteApi } from './clienteApi';

/* eslint-disable @typescript-eslint/no-explicit-any */

/** Adaptador HTTP del asistente: /ia/busqueda y /ia/descripcion. */
export class ApiIA implements AsistenteIA {
  constructor(private readonly api: ClienteApi) {}

  async interpretarBusqueda(texto: string): Promise<BusquedaIA> {
    return busquedaIADesde(await this.api.post<any>('/ia/busqueda', { texto: texto.trim() }));
  }

  async redactarDescripcion(datos: NuevoInmueble, notas: string): Promise<DescripcionIA> {
    return this.api.post<DescripcionIA>('/ia/descripcion', datosDescripcionAJson(datos, notas));
  }
}
