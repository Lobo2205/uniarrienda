import { useState } from 'react';
import { useDependencias } from '../../aplicacion/dependencias';
import { useCarga } from '../../aplicacion/useCarga';
import { fecha } from '../../nucleo/formato';
import { Chip, EstadoVacio, EtiquetaEstado, ItemLista, VistaCarga } from '../componentes/comunes';

import { tr } from '../../nucleo/i18n';
const FILTROS = { pendiente: 'Pendientes', aprobada: 'Aprobadas', todas: 'Todas' } as const;
type Filtro = keyof typeof FILTROS;

/** A13 · Solicitudes recibidas en todos los inmuebles del arrendador. */
export function SolicitudesRecibidas() {
  const { solicitudes } = useDependencias();
  const [filtro, setFiltro] = useState<Filtro>('pendiente');
  const carga = useCarga(() => solicitudes.recibidas(), [solicitudes]);

  return (
    <div style={{ maxWidth: 820, margin: '0 auto' }}>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Solicitudes recibidas')}</h1>
          <p className="subtitulo-pagina">{tr('Estudiantes interesados en tus inmuebles')}</p>
        </div>
      </div>
      <VistaCarga carga={carga}>
        {(todas) => {
          const cuenta = (f: Filtro) => (f === 'todas' ? todas.length : todas.filter((s) => s.estado === f).length);
          const lista = filtro === 'todas' ? todas : todas.filter((s) => s.estado === filtro);
          return (
            <>
              <div className="pestanas">
                {(Object.keys(FILTROS) as Filtro[]).map((f) => (
                  <Chip key={f} activo={filtro === f} onClick={() => setFiltro(f)}>{tr(FILTROS[f])} ({cuenta(f)})</Chip>
                ))}
              </div>
              {lista.length === 0 ? (
                <EstadoVacio icono="bandeja" titulo={tr('Sin solicitudes')}
                  mensaje={tr('Cuando un estudiante solicite uno de tus inmuebles, aparecerá aquí.')} />
              ) : (
                <div className="pila" style={{ gap: 12 }}>
                  {lista.map((s) => (
                    <ItemLista key={s.id} enlace={`/solicitudes/${s.id}`} foto={s.inmuebleFoto}
                      titulo={s.estudianteNombre ?? tr('Estudiante #{0}', { 0: s.estudianteId })}
                      subtitulo={`${s.inmuebleTitulo ?? tr('Inmueble #{0}', { 0: s.inmuebleId })} · ${fecha(s.fecha)}`}
                      derecha={<EtiquetaEstado estado={s.estado} />} />
                  ))}
                </div>
              )}
            </>
          );
        }}
      </VistaCarga>
    </div>
  );
}
