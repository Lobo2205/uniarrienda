import { idiomaActual, tr } from './i18n';

/** 850000 -> "$850.000" */
export function pesos(valor: number): string {
  const n = Math.round(valor);
  return (n < 0 ? '-$' : '$') + String(Math.abs(n)).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
}

const MESES = {
  es: ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'],
  en: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
};

/** Fecha corta: "15 ene 2027" en español, "Jan 15, 2027" en inglés. */
export function fecha(f: Date | string): string {
  const d = typeof f === 'string' ? new Date(f) : f;
  const mes = MESES[idiomaActual()][d.getMonth()];
  return idiomaActual() === 'en' ? `${mes} ${d.getDate()}, ${d.getFullYear()}` : `${d.getDate()} ${mes} ${d.getFullYear()}`;
}

/** "Laura Gómez" -> "LG" */
export function iniciales(nombre: string): string {
  const partes = nombre.trim().split(/\s+/).filter(Boolean);
  if (partes.length === 0) return '?';
  return (partes[0][0] + (partes[1]?.[0] ?? '')).toUpperCase();
}

export const TIPOS_INMUEBLE: Record<string, string> = {
  habitacion: 'Habitación',
  apartamento: 'Apartamento',
  apartaestudio: 'Apartaestudio',
  casa: 'Casa',
};

/** Nombre del tipo de inmueble en el idioma actual. */
export const tipoInmueble = (clave: string): string => tr(TIPOS_INMUEBLE[clave] ?? clave);

/** Fecha de hoy + n días en formato yyyy-mm-dd (para <input type="date">). */
export function fechaInput(diasDesdeHoy = 0): string {
  const d = new Date();
  d.setDate(d.getDate() + diasDesdeHoy);
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const dd = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${mm}-${dd}`;
}
