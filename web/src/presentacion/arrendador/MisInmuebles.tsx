import { useState } from 'react';
import { Link } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useCarga } from '../../aplicacion/useCarga';
import type { Inmueble } from '../../dominio/modelos';
import { useAvisos } from '../componentes/avisos';
import { EstadoVacio, Interruptor, TarjetaInmueble, VistaCarga } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** A02 · Mis inmuebles con disponibilidad (A11) y eliminación (A10). */
export function MisInmuebles() {
  const { inmuebles } = useDependencias();
  const carga = useCarga(() => inmuebles.mios(), [inmuebles]);

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Mis inmuebles')}</h1>
          <p className="subtitulo-pagina">{tr('Activa o pausa la disponibilidad y administra tus publicaciones')}</p>
        </div>
        <Link to="/publicar" className="boton boton-primario">
          <Icono nombre="mas" tamano={18} /> {tr('Publicar inmueble')}</Link>
      </div>
      <VistaCarga carga={carga}>
        {(lista) =>
          lista.length === 0 ? (
            <EstadoVacio icono="edificio" titulo={tr('Aún no publicas inmuebles')}
              mensaje={tr('Publica tu primer inmueble y empieza a recibir solicitudes de estudiantes.')}
              accion={<Link to="/publicar" className="boton boton-primario">{tr('Publicar inmueble')}</Link>} />
          ) : (
            <div className="rejilla-inmuebles">
              {lista.map((i) => (
                <TarjetaInmueble key={i.id} inmueble={i} pie={<Gestion inmueble={i} alEliminar={carga.recargar} />} />
              ))}
            </div>
          )
        }
      </VistaCarga>
    </>
  );
}

function Gestion({ inmueble, alEliminar }: { inmueble: Inmueble; alEliminar: () => Promise<void> }) {
  const { inmuebles } = useDependencias();
  const avisos = useAvisos();
  const [disponible, setDisponible] = useState(inmueble.disponible);
  const [ocupado, setOcupado] = useState(false);

  // Actualización optimista: cambia en pantalla y, si el backend falla, se revierte.
  const cambiar = async (v: boolean) => {
    setDisponible(v);
    setOcupado(true);
    try {
      await inmuebles.cambiarDisponibilidad(inmueble.id, v);
      avisos.ok(v ? tr('Inmueble disponible') : tr('Inmueble marcado como no disponible'));
    } catch (e) {
      setDisponible(!v);
      avisos.error(e);
    } finally {
      setOcupado(false);
    }
  };

  const eliminar = async () => {
    const si = await avisos.confirmar({
      titulo: tr('Eliminar inmueble'),
      mensaje: tr('“{0}” dejará de aparecer en las búsquedas. Esta acción no se puede deshacer.', { 0: inmueble.titulo }),
      si: tr('Eliminar'),
      peligro: true,
    });
    if (!si) return;
    try {
      await inmuebles.eliminar(inmueble.id);
      avisos.ok(tr('Inmueble eliminado'));
      await alEliminar();
    } catch (e) {
      avisos.error(e);
    }
  };

  if (inmueble.estado === 'suspendido') {
    return (
      <span className="crece texto-chico" style={{ fontWeight: 600, color: 'var(--rojo-700)' }}>
        {tr('Suspendido por el administrador')}</span>
    );
  }

  return (
    <>
      <Interruptor etiqueta={tr('Disponible')} activo={disponible} deshabilitado={ocupado} onCambio={cambiar} />
      <span className="crece texto-chico" style={{ fontWeight: 600, color: disponible ? 'var(--verde-700)' : 'var(--n600)' }}>
        {disponible ? tr('Disponible') : tr('No disponible')}
      </span>
      <button className="boton boton-peligro boton-chico" onClick={eliminar} aria-label={tr('Eliminar {0}', { 0: inmueble.titulo })}>
        <Icono nombre="basura" tamano={18} />
      </button>
    </>
  );
}
