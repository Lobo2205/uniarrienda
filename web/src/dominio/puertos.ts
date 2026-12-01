// Puertos de salida: lo que la interfaz NECESITA, sin decir cómo se consigue.
// La carpeta datos/ los implementa con HTTP; las pantallas solo dependen de estas interfaces.

import type {
  BusquedaIA, ConfigCaptcha, DescripcionIA, DatosRegistro, EstadoInmueble, Pagina, Estadisticas, Filtros, Inmueble, InmuebleAdmin, NuevoAdministrador, NuevoInmueble,
  PagoAdmin, Reserva, ReservaAdmin, ReservaConPago, Rol, Solicitud, SolicitudAdmin, Usuario, UsuarioAdmin,
} from './modelos';

export interface Sesion {
  token: string;
  usuario: Usuario;
}

export interface RepositorioAuth {
  establecerToken(token: string | null): void;
  iniciarSesion(correo: string, contrasena: string, captcha?: string | null): Promise<Sesion>;
  configCaptcha(): Promise<ConfigCaptcha>;
  registrarse(datos: DatosRegistro): Promise<Sesion>;
  perfil(): Promise<Usuario>;
  actualizarPerfil(datos: { nombre: string; telefono: string; universidad: string | null }): Promise<Usuario>;
}

export interface RepositorioInmuebles {
  /** Búsqueda paginada: `desde` = cuántos resultados saltar. */
  buscar(filtros: Filtros, desde?: number): Promise<Pagina<Inmueble>>;
  detalle(id: number): Promise<Inmueble>;
  mios(): Promise<Inmueble[]>;
  publicar(datos: NuevoInmueble): Promise<Inmueble>;
  cambiarDisponibilidad(id: number, disponible: boolean): Promise<Inmueble>;
  eliminar(id: number): Promise<void>;
  subirFoto(archivo: File): Promise<string>;
}

export interface RepositorioSolicitudes {
  crear(inmuebleId: number): Promise<Solicitud>;
  mias(): Promise<Solicitud[]>;
  recibidas(): Promise<Solicitud[]>;
  cancelar(id: number): Promise<Solicitud>;
  aprobar(id: number, fechaInicio: string): Promise<Reserva>;
  rechazar(id: number): Promise<Solicitud>;
  reservaPorSolicitud(idSolicitud: number): Promise<ReservaConPago>;
  iniciarPago(idReserva: number): Promise<string>;
  cancelarReserva(idReserva: number): Promise<void>;
}

/** Operaciones del administrador (/admin/...). */
export interface RepositorioAdmin {
  estadisticas(): Promise<Estadisticas>;
  usuarios(filtro?: { rol?: Rol | null; texto?: string }, desde?: number): Promise<Pagina<UsuarioAdmin>>;
  eliminarUsuario(id: number): Promise<void>;
  crearAdministrador(datos: NuevoAdministrador): Promise<Usuario>;
  inmuebles(filtro?: { estado?: EstadoInmueble | null; texto?: string }, desde?: number): Promise<Pagina<InmuebleAdmin>>;
  suspenderInmueble(id: number, suspendido: boolean): Promise<void>;
  eliminarInmueble(id: number): Promise<void>;
  solicitudes(estado?: string | null, desde?: number): Promise<Pagina<SolicitudAdmin>>;
  reservas(estado?: string | null, desde?: number): Promise<Pagina<ReservaAdmin>>;
  pagos(estado?: string | null, desde?: number): Promise<Pagina<PagoAdmin>>;
}

/** Asistente con IA (Gemini en el backend, o reglas locales si no hay clave). */
export interface AsistenteIA {
  /** Opción A: frase libre → filtros. */
  interpretarBusqueda(texto: string): Promise<BusquedaIA>;
  /** Opción B: datos del inmueble → título y descripción sugeridos. */
  redactarDescripcion(datos: NuevoInmueble, notas: string): Promise<DescripcionIA>;
}

/** Conjunto de puertos que la raíz de composición entrega a la interfaz. */
export interface Dependencias {
  auth: RepositorioAuth;
  inmuebles: RepositorioInmuebles;
  solicitudes: RepositorioSolicitudes;
  admin: RepositorioAdmin;
  ia: AsistenteIA;
}
