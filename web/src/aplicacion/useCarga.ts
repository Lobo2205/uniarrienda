import { useCallback, useEffect, useRef, useState, type DependencyList } from 'react';

export interface Carga<T> {
  datos: T | null;
  error: unknown;
  cargando: boolean;
  recargar(): Promise<void>;
  setDatos(d: T): void;
}

/**
 * Ejecuta una consulta asíncrona y expone sus tres estados: cargando, error y datos.
 * Descarta respuestas viejas si llega una más nueva (por ejemplo al escribir en el buscador).
 */
export function useCarga<T>(consulta: () => Promise<T>, deps: DependencyList): Carga<T> {
  const [datos, setDatos] = useState<T | null>(null);
  const [error, setError] = useState<unknown>(null);
  const [cargando, setCargando] = useState(true);
  const turno = useRef(0);

  // eslint-disable-next-line react-hooks/exhaustive-deps
  const ejecutar = useCallback(consulta, deps);

  const recargar = useCallback(async () => {
    const mio = ++turno.current;
    setError(null);
    setCargando(true);
    try {
      const d = await ejecutar();
      if (mio === turno.current) setDatos(d);
    } catch (e) {
      if (mio === turno.current) setError(e);
    } finally {
      if (mio === turno.current) setCargando(false);
    }
  }, [ejecutar]);

  useEffect(() => {
    void recargar();
  }, [recargar]);

  return { datos, error, cargando, recargar, setDatos };
}
