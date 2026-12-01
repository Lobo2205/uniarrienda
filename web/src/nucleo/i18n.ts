// Traducción español → inglés. Las claves son el mismo texto en español, así el código se sigue
// leyendo en español y si falta una traducción se muestra el texto original (nunca queda vacío).
import EN from './traducciones_en.json';

export type Idioma = 'es' | 'en';

const DICCIONARIO = EN as Record<string, string>;
let actual: Idioma = 'es';

/** Textos sin traducción vistos en esta sesión (las pruebas automáticas los revisan). */
export const sinTraducir = new Set<string>();

export function idiomaActual(): Idioma {
  return actual;
}

export function fijarIdioma(idioma: Idioma): void {
  actual = idioma;
  document.documentElement.lang = idioma;
}

/** tr('Hola {nombre}', { nombre: 'Ana' }) → "Hola Ana" o "Hello Ana". */
export function tr(texto: string, vars?: Record<string, string | number>): string {
  let s = texto;
  if (actual === 'en') {
    const traducido = DICCIONARIO[texto];
    if (traducido === undefined) sinTraducir.add(texto);
    else s = traducido;
  }
  if (vars) for (const [k, v] of Object.entries(vars)) s = s.split(`{${k}}`).join(String(v));
  return s;
}

/** Para la consola del navegador y las pruebas E2E. */
(window as unknown as { __sinTraducir: Set<string> }).__sinTraducir = sinTraducir;
