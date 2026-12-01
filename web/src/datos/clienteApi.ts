import { tr } from '../nucleo/i18n';
import { ErrorApi } from '../dominio/errores';
import { URL_API } from '../nucleo/config';

/**
 * Cliente HTTP único de la web. Agrega el token JWT, decodifica JSON
 * y traduce cualquier fallo (sin red, 4xx, 5xx) a un ErrorApi legible.
 */
export class ClienteApi {
  private token: string | null = null;
  private readonly base: string;

  constructor(base: string = URL_API) {
    this.base = base.replace(/\/$/, '');
  }

  establecerToken(token: string | null): void {
    this.token = token;
  }

  get<T = unknown>(ruta: string, query?: Record<string, string>): Promise<T> {
    const qs = query && Object.keys(query).length ? '?' + new URLSearchParams(query).toString() : '';
    return this.enviar<T>('GET', ruta + qs);
  }

  /** GET de un listado paginado: el backend envía el total en el encabezado X-Total-Count. */
  async getPagina<T = unknown>(ruta: string, query: Record<string, string>): Promise<{ datos: T[]; total: number }> {
    const qs = '?' + new URLSearchParams(query).toString();
    let total = 0;
    const datos = await this.enviar<T[]>('GET', ruta + qs, undefined, (r) => {
      total = Number(r.headers.get('X-Total-Count') ?? '0');
    });
    return { datos, total: total || datos.length };
  }

  post<T = unknown>(ruta: string, cuerpo: unknown = {}): Promise<T> {
    return this.enviar<T>('POST', ruta, cuerpo);
  }

  put<T = unknown>(ruta: string, cuerpo: unknown): Promise<T> {
    return this.enviar<T>('PUT', ruta, cuerpo);
  }

  patch<T = unknown>(ruta: string, cuerpo: unknown): Promise<T> {
    return this.enviar<T>('PATCH', ruta, cuerpo);
  }

  delete<T = unknown>(ruta: string): Promise<T> {
    return this.enviar<T>('DELETE', ruta);
  }

  /** POST multipart con el campo `archivo` (lo que espera POST /fotos). */
  subirArchivo<T = unknown>(ruta: string, archivo: File): Promise<T> {
    const datos = new FormData();
    datos.append('archivo', archivo);
    return this.enviar<T>('POST', ruta, datos);
  }

  private async enviar<T>(metodo: string, ruta: string, cuerpo?: unknown, alResponder?: (r: Response) => void): Promise<T> {
    const cabeceras: Record<string, string> = { Accept: 'application/json' };
    if (this.token) cabeceras.Authorization = `Bearer ${this.token}`;
    let body: BodyInit | undefined;
    if (cuerpo instanceof FormData) {
      body = cuerpo; // el navegador pone el Content-Type multipart con su "boundary"
    } else if (cuerpo !== undefined) {
      cabeceras['Content-Type'] = 'application/json';
      body = JSON.stringify(cuerpo);
    }

    const control = new AbortController();
    const espera = setTimeout(() => control.abort(), 15000);
    let r: Response;
    try {
      r = await fetch(this.base + ruta, { method: metodo, headers: cabeceras, body, signal: control.signal });
    } catch (e) {
      if (e instanceof DOMException && e.name === 'AbortError') {
        throw new ErrorApi('El servidor tardó demasiado en responder.');
      }
      throw new ErrorApi('No hay conexión con el servidor. ¿Está encendido el backend?');
    } finally {
      clearTimeout(espera);
    }

    const texto = await r.text();
    let datos: unknown = null;
    if (texto) {
      try {
        datos = JSON.parse(texto);
      } catch {
        datos = texto;
      }
    }
    if (r.ok) {
      alResponder?.(r);
      return datos as T;
    }
    throw new ErrorApi(this.mensaje(datos, r.status), r.status);
  }

  /** FastAPI responde {"detail": "texto"} o, en validación (422), {"detail": [{loc, msg}]}. */
  private mensaje(datos: unknown, codigo: number): string {
    const detalle = (datos as { detail?: unknown } | null)?.detail;
    if (typeof detalle === 'string') return detalle;
    if (Array.isArray(detalle) && detalle.length > 0) {
      const primero = detalle[0] as { loc?: unknown[]; msg?: string };
      const campo = Array.isArray(primero.loc) && primero.loc.length ? String(primero.loc[primero.loc.length - 1]) : '';
      const msg = primero.msg ?? tr('Dato inválido');
      return campo ? tr('Revisa el campo "{0}": {1}', { 0: campo, 1: msg }) : msg;
    }
    if (codigo === 401) return tr('Tu sesión expiró. Vuelve a iniciar sesión.');
    if (codigo >= 500) return tr('Error del servidor ({0}).', { 0: codigo });
    return tr('Error inesperado ({0}).', { 0: codigo });
  }
}
