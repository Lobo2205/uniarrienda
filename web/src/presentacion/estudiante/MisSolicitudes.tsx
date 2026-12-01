import { useState } from 'react';
import { Link } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useCarga } from '../../aplicacion/useCarga';
import type { Solicitud } from '../../dominio/modelos';
import { fecha } from '../../nucleo/formato';
import { Chip, EstadoVacio, EtiquetaEstado, ItemLista, VistaCarga } from '../componentes/comunes';

import { tr } from '../../nucleo/i18n';
const FILTROS = { todas: 'Todas', pendiente: 'Pendientes', aprobada: 'Aprobadas', otras: 'Cerradas' } as const;
type Filtro = keyof typeof FILTROS;

const pasa = (f: Filtro, s: Solicitud) =>
  f === 'todas' ? true : f === 'otras' ? s.estado === 'rechazada' || s.estado === 'cancelada' : s.estado === f;

/** E11 · Mis solicitudes, con filtro por estado. */
export function MisSolicitudes() {
  const { solicitudes } = useDependencias();
  const [filtro, setFiltro] = useState<Filtro>('todas');
  const carga = useCarga(() => solicitudes.mias(), [solicitudes]);

  return (
    <div style={{ maxWidth: 820, margin: '0 auto' }}>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Mis solicitudes')}</h1>
          <p className="subtitulo-pagina">{tr('Sigue el estado de cada inmueble que pediste')}</p>
        </div>
      </div>
      <VistaCarga carga={carga}>
        {(todas) => {
          const lista = todas.filter((s) => pasa(filtro, s));
          return (
            <>
              <div className="pestanas">
                {(Object.keys(FILTROS) as Filtro[]).map((f) => (
                  <Chip key={f} activo={filtro === f} onClick={() => setFiltro(f)}>
                    {tr(FILTROS[f])} ({todas.filter((s) => pasa(f, s)).length})
                  </Chip>
                ))}
              </div>
              {lista.length === 0 ? (
                <EstadoVacio
                  icono="documento"
                  titulo={todas.length === 0 ? tr('Aún no has enviado solicitudes') : tr('Nada por aquí')}
                  mensaje={todas.length === 0 ? tr('Busca un inmueble y envía tu primera solicitud.') : tr('No hay solicitudes con este estado.')}
                  accion={todas.length === 0 ? <Link to="/buscar" className="boton boton-primario">{tr('Buscar inmuebles')}</Link> : undefined}
                />
              ) : (
                <div className="pila" style={{ gap: 12 }}>
                  {lista.map((s) => (
                    <ItemLista
                      key={s.id}
                      enlace={`/mis-solicitudes/${s.id}`}
                      foto={s.inmuebleFoto}
                      titulo={s.inmuebleTitulo ?? tr('Inmueble #{0}', { 0: s.inmuebleId })}
                      subtitulo={tr('Enviada el {0}', { 0: fecha(s.fecha) })}
                      precio={s.inmueblePrecio}
                      derecha={
                        <div className="pila" style={{ gap: 4, alignItems: 'flex-end' }}>
                          <EtiquetaEstado estado={s.estado} />
                          {s.estado === 'aprobada' && <span className="texto-chico precio">{tr('Pagar')}</span>}
                        </div>
                      }
                    />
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
