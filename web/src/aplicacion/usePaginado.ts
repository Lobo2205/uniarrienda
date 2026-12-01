import { useRef, useState, type DependencyList } from 'react';
import type { Pagina } from '../dominio/modelos';
import { useCarga, type Carga } from './useCarga';

export interface Paginado<T> extends Carga<Pagina<T>> {
  /** Trae la página siguiente y la agrega al final. */
  verMas(): Promise<void>;
  cargandoMas: boolean;
  errorMas: unknown;
  hayMas: boolean;
}

/**
 * Listado paginado con botón "Ver más". Carga la primera página con useCarga
 * y agrega las siguientes pidiendo `consulta(desde)` con desde = elementos ya cargados.
 * Se agregó tras las pruebas de carga: antes cada lista traía toda la base de una vez.
 */
export function usePaginado<T>(consulta: (desde: number) => Promise<Pagina<T>>, deps: DependencyList): Paginado<T> {
  const carga = useCarga(() => consulta(0), deps);
  const [cargandoMas, setCargandoMas] = useState(false);
  const [errorMas, setErrorMas] = useState<unknown>(null);
  const ultima = useRef(consulta);
  ultima.current = consulta;

  const verMas = async () => {
    const actual = carga.datos;
    if (!actual || cargandoMas) return;
    setCargandoMas(true);
    setErrorMas(null);
    try {
      const siguiente = await ultima.current(actual.elementos.length);
      carga.setDatos({ elementos: [...actual.elementos, ...siguiente.elementos], total: siguiente.total });
    } catch (e) {
      setErrorMas(e);
    } finally {
      setCargandoMas(false);
    }
  };

  const hayMas = !!carga.datos && carga.datos.elementos.length < carga.datos.total;
  return { ...carga, verMas, cargandoMas, errorMas, hayMas };
}
