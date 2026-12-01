import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react';
import { fijarIdioma, type Idioma } from '../nucleo/i18n';

export type Tema = 'claro' | 'oscuro';

interface Preferencias {
  tema: Tema;
  idioma: Idioma;
  cambiarTema(): void;
  cambiarIdioma(): void;
}

const CLAVE_TEMA = 'ua_tema';
const CLAVE_IDIOMA = 'ua_idioma';
const Contexto = createContext<Preferencias | null>(null);

function leer(clave: string): string | null {
  try {
    return localStorage.getItem(clave);
  } catch {
    return null;
  }
}

function guardar(clave: string, valor: string): void {
  try {
    localStorage.setItem(clave, valor);
  } catch {
    /* sin almacenamiento: dura mientras la pestaña esté abierta */
  }
}

function aplicarTema(tema: Tema): void {
  document.documentElement.dataset.tema = tema;
}

/** Valores iniciales: lo guardado; si no hay nada, el tema y el idioma del sistema operativo. */
export function temaInicial(): Tema {
  const g = leer(CLAVE_TEMA);
  if (g === 'claro' || g === 'oscuro') return g;
  return window.matchMedia?.('(prefers-color-scheme: dark)').matches ? 'oscuro' : 'claro';
}

export function idiomaInicial(): Idioma {
  const g = leer(CLAVE_IDIOMA);
  if (g === 'es' || g === 'en') return g;
  return navigator.language?.toLowerCase().startsWith('en') ? 'en' : 'es';
}

/** Tema claro/oscuro e idioma español/inglés, guardados en el navegador. */
export function ProveedorPreferencias({ children }: { children: ReactNode }) {
  const [tema, setTema] = useState<Tema>(() => {
    const t = temaInicial();
    aplicarTema(t);
    return t;
  });
  const [idioma, setIdioma] = useState<Idioma>(() => {
    const i = idiomaInicial();
    fijarIdioma(i);
    return i;
  });

  const cambiarTema = useCallback(() => {
    setTema((actual) => {
      const nuevo: Tema = actual === 'claro' ? 'oscuro' : 'claro';
      aplicarTema(nuevo);
      guardar(CLAVE_TEMA, nuevo);
      return nuevo;
    });
  }, []);

  const cambiarIdioma = useCallback(() => {
    setIdioma((actual) => {
      const nuevo: Idioma = actual === 'es' ? 'en' : 'es';
      fijarIdioma(nuevo);
      guardar(CLAVE_IDIOMA, nuevo);
      return nuevo;
    });
  }, []);

  const valor = useMemo(() => ({ tema, idioma, cambiarTema, cambiarIdioma }), [tema, idioma, cambiarTema, cambiarIdioma]);
  return <Contexto.Provider value={valor}>{children}</Contexto.Provider>;
}

export function usePreferencias(): Preferencias {
  const p = useContext(Contexto);
  if (!p) throw new Error('Falta ProveedorPreferencias en la raíz de la app');
  return p;
}
