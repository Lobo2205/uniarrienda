import { useEffect, useState, type ReactNode } from 'react';
import { Icono } from '../componentes/Icono';

/** Devuelve `valor` después de que deja de cambiar por `ms` milisegundos (para no consultar en cada tecla). */
export function useDemora<T>(valor: T, ms = 400): T {
  const [demorado, setDemorado] = useState(valor);
  useEffect(() => {
    const t = setTimeout(() => setDemorado(valor), ms);
    return () => clearTimeout(t);
  }, [valor, ms]);
  return demorado;
}

export function Buscador({ valor, onCambio, placeholder }: {
  valor: string;
  onCambio: (v: string) => void;
  placeholder: string;
}) {
  return (
    <div className="entrada-icono">
      <Icono nombre="buscar" tamano={18} />
      <input className="entrada" type="search" placeholder={placeholder} value={valor}
        onChange={(e) => onCambio(e.target.value)} aria-label={placeholder} />
    </div>
  );
}

/** Tabla con encabezados; si no hay filas muestra un mensaje en lugar de la tabla vacía. */
export function Tabla({ columnas, vacio, children, hayFilas }: {
  columnas: (string | { texto: string; clase: string })[];
  vacio: string;
  hayFilas: boolean;
  children: ReactNode;
}) {
  if (!hayFilas) {
    return (
      <div className="tabla-envoltura centro" style={{ padding: 32 }}>
        <span className="texto-suave">{vacio}</span>
      </div>
    );
  }
  return (
    <div className="tabla-envoltura">
      <table className="tabla">
        <thead>
          <tr>
            {columnas.map((c) =>
              typeof c === 'string' ? <th key={c}>{c}</th> : <th key={c.texto} className={c.clase}>{c.texto}</th>,
            )}
          </tr>
        </thead>
        <tbody>{children}</tbody>
      </table>
    </div>
  );
}
