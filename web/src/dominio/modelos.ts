// Entidades del dominio (modelo V7) y su conversión desde el JSON del backend.
// Las pantallas solo conocen estos tipos, nunca la forma cruda del JSON.

/* eslint-disable @typescript-eslint/no-explicit-any */
type Json = any;

export type Rol = 'estudiante' | 'arrendador' | 'administrador';
export type EstadoInmueble = 'publicado' | 'suspendido' | 'eliminado';
export type TipoInmueble = 'habitacion' | 'apartamento' | 'apartaestudio' | 'casa';
export type EstadoSolicitud = 'pendiente' | 'aprobada' | 'rechazada' | 'cancelada';
export type EstadoReserva = 'activa' | 'cancelada' | 'confirmada';
export type EstadoPago = 'sin_iniciar' | 'pendiente' | 'confirmando' | 'aprobado' | 'rechazado';

export interface Usuario {
  id: number;
  nombre: string;
  correo: string;
  telefono: string;
  rol: Rol;
  universidad: string | null;
}

export interface Especificaciones {
  habitaciones: number;
  banos: number;
  cocina: boolean;
  estacionamiento: boolean;
  mascotas: boolean;
  wifi: boolean;
  serviciosIncluidos: boolean;
}

export interface Foto {
  url: string;
  espacio: string;
}

export interface Anfitrion {
  id: number;
  nombre: string;
  telefono: string;
}

export interface Inmueble {
  id: number;
  arrendadorId: number;
  titulo: string;
  descripcion: string;
  precio: number;
  tipo: TipoInmueble;
  disponible: boolean;
  estado: string;
  fechaPublicacion: string;
  direccion: string;
  barrio: string;
  latitud: number | null;
  longitud: number | null;
  especificaciones: Especificaciones;
  fotos: Foto[];
  requisitos: string[];
  anfitrion: Anfitrion | null;
}

export interface Solicitud {
  id: number;
  estudianteId: number;
  inmuebleId: number;
  estado: EstadoSolicitud;
  fecha: string;
  inmuebleTitulo: string | null;
  inmueblePrecio: number | null;
  inmuebleFoto: string | null;
  estudianteNombre: string | null;
  estudianteUniversidad: string | null;
  idReserva: number | null;
}

export interface Reserva {
  id: number;
  solicitudId: number;
  inmuebleId: number;
  estudianteId: number;
  arrendadorId: number;
  fechaInicio: string;
  monto: number;
  estado: EstadoReserva;
  fechaCreacion: string;
}

export interface Pago {
  id: number;
  monto: number;
  pasarela: string;
  referencia: string | null;
  estado: EstadoPago;
  fechaPago: string | null;
}

export interface ReservaConPago {
  reserva: Reserva;
  pago: Pago;
  urlPago: string | null; // solo llega cuando el pago está pendiente
}

export interface DatosRegistro {
  nombre: string;
  correo: string;
  contrasena: string;
  telefono: string;
  rol: Exclude<Rol, 'administrador'>; // el admin no se registra desde la app
  universidad?: string;
  captchaToken?: string | null;
}

/** GET /captcha/config: si el backend exige captcha y con qué clave pública. */
export interface ConfigCaptcha {
  activo: boolean;
  claveSitio: string | null;
}

export interface NuevoInmueble {
  titulo: string;
  descripcion: string;
  precio: number;
  tipo: TipoInmueble;
  direccion: string;
  barrio: string;
  latitud: number | null;
  longitud: number | null;
  especificaciones: Especificaciones;
  fotos: Foto[];
  requisitos: string[];
}

export interface Filtros {
  texto: string;
  tipo: TipoInmueble | null;
  precioMin: number | null;
  precioMax: number | null;
  barrio: string;
  wifi: boolean;
  mascotas: boolean;
}

// ---------- Valores iniciales ----------
export const especificacionesVacias = (): Especificaciones => ({
  habitaciones: 1,
  banos: 1,
  cocina: false,
  estacionamiento: false,
  mascotas: false,
  wifi: false,
  serviciosIncluidos: false,
});

export const filtrosVacios = (): Filtros => ({
  texto: '',
  tipo: null,
  precioMin: null,
  precioMax: null,
  barrio: '',
  wifi: false,
  mascotas: false,
});

export const nuevoInmuebleVacio = (): NuevoInmueble => ({
  titulo: '',
  descripcion: '',
  precio: 0,
  tipo: 'habitacion',
  direccion: '',
  barrio: '',
  latitud: null,
  longitud: null,
  especificaciones: especificacionesVacias(),
  fotos: [],
  requisitos: [],
});

export function filtrosActivos(f: Filtros): number {
  return [f.tipo, f.precioMin, f.precioMax, f.barrio.trim() || null, f.wifi || null, f.mascotas || null].filter(
    (x) => x !== null,
  ).length;
}

/** Convierte los filtros en los parámetros de GET /inmuebles (solo los activos). */
export function filtrosAQuery(f: Filtros): Record<string, string> {
  const q: Record<string, string> = {};
  if (f.texto.trim()) q.texto = f.texto.trim();
  if (f.tipo) q.tipo = f.tipo;
  if (f.precioMin !== null) q.precio_min = String(f.precioMin);
  if (f.precioMax !== null) q.precio_max = String(f.precioMax);
  if (f.barrio.trim()) q.barrio = f.barrio.trim();
  if (f.wifi) q.wifi = 'true';
  if (f.mascotas) q.mascotas = 'true';
  return q;
}

// ---------- JSON -> dominio ----------
export const usuarioDesde = (j: Json): Usuario => ({
  id: j.id_usuario,
  nombre: j.nombre,
  correo: j.correo,
  telefono: j.telefono ?? '',
  rol: j.rol,
  universidad: j.universidad ?? null,
});

const especificacionesDesde = (j: Json = {}): Especificaciones => ({
  habitaciones: j.habitaciones ?? 1,
  banos: j.banos ?? 1,
  cocina: !!j.cocina,
  estacionamiento: !!j.estacionamiento,
  mascotas: !!j.mascotas,
  wifi: !!j.wifi,
  serviciosIncluidos: !!j.servicios_incluidos,
});

export const inmuebleDesde = (j: Json): Inmueble => ({
  id: j.id_inmueble,
  arrendadorId: j.arrendador_id,
  titulo: j.titulo,
  descripcion: j.descripcion ?? '',
  precio: j.precio,
  tipo: j.tipo,
  disponible: j.disponibilidad ?? true,
  estado: j.estado ?? 'publicado',
  fechaPublicacion: j.fecha_publicacion,
  direccion: j.ubicacion?.direccion ?? '',
  barrio: j.ubicacion?.barrio ?? '',
  latitud: j.ubicacion?.latitud ?? null,
  longitud: j.ubicacion?.longitud ?? null,
  especificaciones: especificacionesDesde(j.especificaciones),
  fotos: (j.fotografias ?? []).map((f: Json) => ({ url: f.url, espacio: f.espacio ?? 'general' })),
  requisitos: (j.requisitos ?? []).map(String),
  anfitrion: j.arrendador
    ? { id: j.arrendador.id_usuario, nombre: j.arrendador.nombre, telefono: j.arrendador.telefono ?? '' }
    : null,
});

export const solicitudDesde = (j: Json): Solicitud => ({
  id: j.id_solicitud,
  estudianteId: j.estudiante_id,
  inmuebleId: j.inmueble_id,
  estado: j.estado,
  fecha: j.fecha_solicitud,
  inmuebleTitulo: j.inmueble_titulo ?? null,
  inmueblePrecio: j.inmueble_precio ?? null,
  inmuebleFoto: j.inmueble_foto ?? null,
  estudianteNombre: j.estudiante_nombre ?? null,
  estudianteUniversidad: j.estudiante_universidad ?? null,
  idReserva: j.id_reserva ?? null,
});

export const reservaDesde = (j: Json): Reserva => ({
  id: j.id_reserva,
  solicitudId: j.solicitud_id,
  inmuebleId: j.inmueble_id,
  estudianteId: j.estudiante_id,
  arrendadorId: j.arrendador_id,
  fechaInicio: j.fecha_inicio,
  monto: j.monto,
  estado: j.estado,
  fechaCreacion: j.fecha_creacion,
});

export const pagoDesde = (j: Json): Pago => ({
  id: j.id_pago,
  monto: j.monto,
  pasarela: j.pasarela ?? '',
  referencia: j.referencia ?? null,
  estado: j.estado,
  fechaPago: j.fecha_pago ?? null,
});

export const reservaConPagoDesde = (j: Json): ReservaConPago => ({
  reserva: reservaDesde(j.reserva),
  pago: pagoDesde(j.pago),
  urlPago: j.url_pago ?? null,
});

// ---------- dominio -> JSON ----------
export const nuevoInmuebleAJson = (d: NuevoInmueble) => ({
  titulo: d.titulo.trim(),
  descripcion: d.descripcion.trim(),
  precio: d.precio,
  tipo: d.tipo,
  direccion: d.direccion.trim(),
  barrio: d.barrio.trim(),
  ...(d.latitud != null && d.longitud != null ? { latitud: d.latitud, longitud: d.longitud } : {}),
  especificaciones: {
    habitaciones: d.especificaciones.habitaciones,
    banos: d.especificaciones.banos,
    cocina: d.especificaciones.cocina,
    estacionamiento: d.especificaciones.estacionamiento,
    mascotas: d.especificaciones.mascotas,
    wifi: d.especificaciones.wifi,
    servicios_incluidos: d.especificaciones.serviciosIncluidos,
  },
  fotografias: d.fotos.map((f) => ({ url: f.url, espacio: f.espacio })),
  requisitos: d.requisitos,
});

// ---------- Asistente con IA ----------
export type FuenteIA = 'gemini' | 'reglas';

/** Resultado de POST /ia/busqueda: los filtros que la IA entendió de la frase. */
export interface BusquedaIA {
  filtros: Filtros;
  entendido: boolean;
  fuente: FuenteIA;
}

/** Resultado de POST /ia/descripcion. */
export interface DescripcionIA {
  titulo: string;
  descripcion: string;
  fuente: FuenteIA;
}

export const busquedaIADesde = (j: Json): BusquedaIA => ({
  filtros: {
    texto: j.texto ?? '',
    tipo: j.tipo ?? null,
    precioMin: j.precio_min ?? null,
    precioMax: j.precio_max ?? null,
    barrio: j.barrio ?? '',
    wifi: j.wifi === true,
    mascotas: j.mascotas === true,
  },
  entendido: !!j.entendido,
  fuente: j.fuente,
});

/** Datos del inmueble que se mandan a la IA para redactar (incluye notas libres del arrendador). */
export const datosDescripcionAJson = (d: NuevoInmueble, notas: string) => {
  const { especificaciones, ...resto } = nuevoInmuebleAJson(d);
  return { tipo: resto.tipo, barrio: resto.barrio, precio: resto.precio, especificaciones,
           requisitos: resto.requisitos, notas: notas.trim() };
};

// ---------- Administrador ----------
export const NOMBRE_ROL: Record<Rol, string> = {
  estudiante: 'Estudiante',
  arrendador: 'Arrendador',
  administrador: 'Administrador',
};

export interface Estadisticas {
  usuarios: number;
  estudiantes: number;
  arrendadores: number;
  administradores: number;
  inmuebles: number;
  inmueblesDisponibles: number;
  inmueblesSuspendidos: number;
  solicitudes: number;
  solicitudesPendientes: number;
  reservas: number;
  reservasConfirmadas: number;
  pagosAprobados: number;
  ingresos: number;
}

export interface UsuarioAdmin {
  id: number;
  nombre: string;
  correo: string;
  telefono: string;
  rol: Rol;
  universidad: string | null;
  inmuebles: number;
  solicitudes: number;
}

export interface InmuebleAdmin {
  id: number;
  titulo: string;
  precio: number;
  tipo: TipoInmueble;
  barrio: string;
  disponible: boolean;
  estado: EstadoInmueble;
  fechaPublicacion: string;
  arrendadorId: number;
  arrendadorNombre: string;
  foto: string | null;
}

export interface SolicitudAdmin {
  id: number;
  estado: EstadoSolicitud;
  fecha: string;
  inmuebleId: number;
  inmuebleTitulo: string;
  estudianteId: number;
  estudianteNombre: string;
  arrendadorNombre: string;
}

export interface ReservaAdmin {
  id: number;
  solicitudId: number;
  estado: EstadoReserva;
  fechaInicio: string;
  monto: number;
  inmuebleTitulo: string;
  estudianteNombre: string;
  arrendadorNombre: string;
  pagoEstado: EstadoPago | null;
}

export interface PagoAdmin {
  id: number;
  reservaId: number;
  monto: number;
  pasarela: string;
  referencia: string | null;
  estado: EstadoPago;
  fechaPago: string | null;
  inmuebleTitulo: string;
  estudianteNombre: string;
  arrendadorNombre: string;
}

export interface NuevoAdministrador {
  nombre: string;
  correo: string;
  contrasena: string;
  telefono: string;
}

export const estadisticasDesde = (j: Json): Estadisticas => ({
  usuarios: j.usuarios,
  estudiantes: j.estudiantes,
  arrendadores: j.arrendadores,
  administradores: j.administradores,
  inmuebles: j.inmuebles,
  inmueblesDisponibles: j.inmuebles_disponibles,
  inmueblesSuspendidos: j.inmuebles_suspendidos,
  solicitudes: j.solicitudes,
  solicitudesPendientes: j.solicitudes_pendientes,
  reservas: j.reservas,
  reservasConfirmadas: j.reservas_confirmadas,
  pagosAprobados: j.pagos_aprobados,
  ingresos: j.ingresos,
});

export const usuarioAdminDesde = (j: Json): UsuarioAdmin => ({
  id: j.id_usuario,
  nombre: j.nombre,
  correo: j.correo,
  telefono: j.telefono ?? '',
  rol: j.rol,
  universidad: j.universidad ?? null,
  inmuebles: j.inmuebles ?? 0,
  solicitudes: j.solicitudes ?? 0,
});

export const inmuebleAdminDesde = (j: Json): InmuebleAdmin => ({
  id: j.id_inmueble,
  titulo: j.titulo,
  precio: j.precio,
  tipo: j.tipo,
  barrio: j.barrio,
  disponible: j.disponibilidad,
  estado: j.estado,
  fechaPublicacion: j.fecha_publicacion,
  arrendadorId: j.arrendador_id,
  arrendadorNombre: j.arrendador_nombre,
  foto: j.foto ?? null,
});

export const solicitudAdminDesde = (j: Json): SolicitudAdmin => ({
  id: j.id_solicitud,
  estado: j.estado,
  fecha: j.fecha_solicitud,
  inmuebleId: j.inmueble_id,
  inmuebleTitulo: j.inmueble_titulo,
  estudianteId: j.estudiante_id,
  estudianteNombre: j.estudiante_nombre,
  arrendadorNombre: j.arrendador_nombre,
});

export const reservaAdminDesde = (j: Json): ReservaAdmin => ({
  id: j.id_reserva,
  solicitudId: j.solicitud_id,
  estado: j.estado,
  fechaInicio: j.fecha_inicio,
  monto: j.monto,
  inmuebleTitulo: j.inmueble_titulo,
  estudianteNombre: j.estudiante_nombre,
  arrendadorNombre: j.arrendador_nombre,
  pagoEstado: j.pago_estado ?? null,
});

export const pagoAdminDesde = (j: Json): PagoAdmin => ({
  id: j.id_pago,
  reservaId: j.reserva_id,
  monto: j.monto,
  pasarela: j.pasarela,
  referencia: j.referencia ?? null,
  estado: j.estado,
  fechaPago: j.fecha_pago ?? null,
  inmuebleTitulo: j.inmueble_titulo,
  estudianteNombre: j.estudiante_nombre,
  arrendadorNombre: j.arrendador_nombre,
});

/** Una parte de un listado paginado: los elementos y cuántos hay en total en el servidor. */
export interface Pagina<T> {
  elementos: T[];
  total: number;
}
