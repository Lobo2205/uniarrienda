import { useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { usePaginado } from '../../aplicacion/usePaginado';
import type { EstadoInmueble, InmuebleAdmin } from '../../dominio/modelos';
import { fecha, pesos, tipoInmueble } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { BotonAccion, Chip, EtiquetaEstado, Foto, VerMas, VistaCarga } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';
import { Buscador, Tabla, useDemora } from './comunesAdmin';

import { tr } from '../../nucleo/i18n';
const ESTADOS: [EstadoInmueble | null, string][] = [[null, 'Todos'], ['publicado', 'Publicados'], ['suspendido', 'Suspendidos']];

/** AD03 · Inmuebles: todos los publicados y suspendidos, con suspender/reactivar y eliminar. */
export function InmueblesAdmin() {
  const { admin } = useDependencias();
  const avisos = useAvisos();
  const [params, setParams] = useSearchParams();
  const estado = (params.get('estado') as EstadoInmueble | null) ?? null;
  const [texto, setTexto] = useState('');
  const busqueda = useDemora(texto);
  const carga = usePaginado((desde) => admin.inmuebles({ estado, texto: busqueda }, desde), [admin, estado, busqueda]);

  const elegir = (e: EstadoInmueble | null) => {
    const p = new URLSearchParams(params);
    if (e) p.set('estado', e); else p.delete('estado');
    setParams(p, { replace: true });
  };

  const suspender = async (i: InmuebleAdmin, suspendido: boolean) => {
    if (suspendido) {
      const si = await avisos.confirmar({
        titulo: tr('Suspender publicación'),
        mensaje: tr('"{0}" dejará de aparecer en la búsqueda y se rechazarán sus solicitudes pendientes. El arrendador no podrá reactivarla; solo un administrador.', { 0: i.titulo }),
        si: tr('Suspender'),
        peligro: true,
      });
      if (!si) return;
    }
    try {
      await admin.suspenderInmueble(i.id, suspendido);
      avisos.ok(suspendido ? tr('Publicación suspendida') : tr('Publicación reactivada'));
      await carga.recargar();
    } catch (e) {
      avisos.error(e);
    }
  };

  const eliminar = async (i: InmuebleAdmin) => {
    const si = await avisos.confirmar({
      titulo: tr('Eliminar inmueble'),
      mensaje: tr('"{0}" de {1} se eliminará y se rechazarán sus solicitudes pendientes. No se puede eliminar si tiene una reserva activa o confirmada.', { 0: i.titulo, 1: i.arrendadorNombre }),
      si: tr('Eliminar'),
      peligro: true,
    });
    if (!si) return;
    try {
      await admin.eliminarInmueble(i.id);
      avisos.ok(tr('Inmueble eliminado'));
      await carga.recargar();
    } catch (e) {
      avisos.error(e);
    }
  };

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Inmuebles')}</h1>
          <p className="subtitulo-pagina">{tr('Todas las publicaciones de los arrendadores')}</p>
        </div>
      </div>

      <div className="barra-admin">
        <Buscador valor={texto} onCambio={setTexto} placeholder={tr('Buscar por título o barrio')} />
        <div className="chips">
          {ESTADOS.map(([e, nombre]) => (
            <Chip key={nombre} activo={estado === e} onClick={() => elegir(e)}>{tr(nombre)}</Chip>
          ))}
        </div>
      </div>

      <VistaCarga carga={carga}>
        {({ elementos: lista }) => (
          <>
          <Tabla hayFilas={lista.length > 0} vacio={tr('No hay inmuebles con esos filtros.')}
            columnas={[tr('Inmueble'), tr('Arrendador'), { texto: tr('Precio'), clase: 'num' }, tr('Publicado'), tr('Estado'),
              { texto: tr('Acciones'), clase: 'acciones' }]}>
            {lista.map((i) => (
              <tr key={i.id}>
                <td>
                  <div className="celda-persona">
                    <div className="miniatura"><Foto url={i.foto} /></div>
                    <div style={{ minWidth: 0 }}>
                      <Link to={`/inmuebles/${i.id}`} className="recortar" style={{ display: 'block', fontWeight: 700 }}>
                        {i.titulo}
                      </Link>
                      <span className="texto-chico texto-suave">{tipoInmueble(i.tipo)} · {i.barrio}</span>
                    </div>
                  </div>
                </td>
                <td>{i.arrendadorNombre}</td>
                <td className="num"><strong>{pesos(i.precio)}</strong></td>
                <td className="texto-chico">{fecha(i.fechaPublicacion)}</td>
                <td>
                  <EtiquetaEstado estado={i.estado} />
                  {i.estado === 'publicado' && !i.disponible && (
                    <div className="texto-chico texto-suave" style={{ marginTop: 2 }}>{tr('No disponible')}</div>
                  )}
                </td>
                <td className="acciones">
                  {i.estado === 'suspendido' ? (
                    <BotonAccion chico variante="secundario" accion={() => suspender(i, false)}>
                      <Icono nombre="refrescar" tamano={16} /> {tr('Reactivar')}</BotonAccion>
                  ) : (
                    <BotonAccion chico variante="secundario" accion={() => suspender(i, true)}>
                      <Icono nombre="prohibido" tamano={16} /> {tr('Suspender')}</BotonAccion>
                  )}
                  <button className="boton boton-peligro boton-chico" aria-label={tr('Eliminar {0}', { 0: i.titulo })}
                    title={tr('Eliminar')} onClick={() => void eliminar(i)}>
                    <Icono nombre="basura" tamano={18} />
                  </button>
                </td>
              </tr>
            ))}
          </Tabla>
          <VerMas paginado={carga} />
          </>
        )}
      </VistaCarga>
    </>
  );
}
