import {
  reservaConPagoDesde, reservaDesde, solicitudDesde, type Reserva, type ReservaConPago, type Solicitud,
} from '../dominio/modelos';
import type { RepositorioSolicitudes } from '../dominio/puertos';
import type { ClienteApi } from './clienteApi';

/* eslint-disable @typescript-eslint/no-explicit-any */

/** Adaptador HTTP de RepositorioSolicitudes: /solicitudes, /reservas e inicio del pago. */
export class ApiSolicitudes implements RepositorioSolicitudes {
  constructor(private readonly api: ClienteApi) {}

  async crear(inmuebleId: number): Promise<Solicitud> {
    return solicitudDesde(await this.api.post('/solicitudes', { inmueble_id: inmuebleId }));
  }

  async mias(): Promise<Solicitud[]> {
    return (await this.api.get<any[]>('/solicitudes/mias')).map(solicitudDesde);
  }

  async recibidas(): Promise<Solicitud[]> {
    return (await this.api.get<any[]>('/solicitudes/recibidas')).map(solicitudDesde);
  }

  async cancelar(id: number): Promise<Solicitud> {
    return solicitudDesde(await this.api.post(`/solicitudes/${id}/cancelar`));
  }

  /** fechaInicio en formato yyyy-mm-dd (lo que entrega <input type="date">). */
  async aprobar(id: number, fechaInicio: string): Promise<Reserva> {
    return reservaDesde(await this.api.post(`/solicitudes/${id}/aprobar`, { fecha_inicio: `${fechaInicio}T00:00:00` }));
  }

  async rechazar(id: number): Promise<Solicitud> {
    return solicitudDesde(await this.api.post(`/solicitudes/${id}/rechazar`));
  }

  async reservaPorSolicitud(idSolicitud: number): Promise<ReservaConPago> {
    return reservaConPagoDesde(await this.api.get(`/reservas/por-solicitud/${idSolicitud}`));
  }

  async iniciarPago(idReserva: number): Promise<string> {
    return (await this.api.post<{ url_pago: string }>(`/reservas/${idReserva}/iniciar-pago`)).url_pago;
  }

  async cancelarReserva(idReserva: number): Promise<void> {
    await this.api.post(`/reservas/${idReserva}/cancelar`);
  }
}
