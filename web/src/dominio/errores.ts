import { tr } from '../nucleo/i18n';

/** Error que la interfaz muestra al usuario. `codigo` es el estado HTTP (0 = sin conexión). */
export class ErrorApi extends Error {
  readonly codigo: number;

  constructor(mensaje: string, codigo = 0) {
    super(mensaje);
    this.name = 'ErrorApi';
    this.codigo = codigo;
  }

  get noAutorizado(): boolean {
    return this.codigo === 401;
  }
}

/** Texto para mostrar. Los mensajes del backend y de la interfaz están en español: aquí se traducen. */
export function textoError(e: unknown): string {
  if (e instanceof Error) return tr(e.message);
  return tr('Error inesperado');
}
