import { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useCarga } from '../../aplicacion/useCarga';
import { ErrorApi } from '../../dominio/errores';
import type { Solicitud } from '../../dominio/modelos';
import { fecha, fechaInput, iniciales } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { Aviso, BotonAccion, EtiquetaEstado, ItemLista, ListaDatos, VistaCarga, Volver } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** A14 · Detalle de solicitud: aprobar (eligiendo fecha de inicio) o rechazar. */
export function DetalleSolicitudArrendador() {
  const { id } = useParams();
  const { solicitudes } = useDependencias();
  const avisos = useAvisos();
  const navegar = useNavigate();
  const [aprobando, setAprobando] = useState(false);
  const carga = useCarga(async () => {
    const s = (await solicitudes.recibidas()).find((x) => x.id === Number(id));
    if (!s) throw new ErrorApi('No encontramos esta solicitud.', 404);
    return s;
  }, [id, solicitudes]);

  const rechazar = async (s: Solicitud) => {
    const si = await avisos.confirmar({
      titulo: tr('Rechazar solicitud'),
      mensaje: tr('{0} verá la solicitud como rechazada.', { 0: s.estudianteNombre ?? 'El estudiante' }),
      si: tr('Rechazar'),
      peligro: true,
    });
    if (!si) return;
    try {
      await solicitudes.rechazar(s.id);
      avisos.ok(tr('Solicitud rechazada'));
      await carga.recargar();
    } catch (e) {
      avisos.error(e);
    }
  };

  const aprobar = async (s: Solicitud, fechaInicio: string) => {
    try {
      await solicitudes.aprobar(s.id, fechaInicio);
      avisos.ok(tr('Solicitud aprobada. Se creó la reserva.'));
      // Siguiente paso del flujo V7: iniciar el pago desde la reserva.
      navegar(`/reservas/${s.id}`);
    } catch (e) {
      avisos.error(e);
    }
  };

  return (
    <div style={{ maxWidth: 720, margin: '0 auto' }}>
      <Volver a="/solicitudes" texto={tr('Solicitudes')} />
      <VistaCarga carga={carga}>
        {(s) => {
          const nombre = s.estudianteNombre ?? tr('Estudiante #{0}', { 0: s.estudianteId });
          return (
            <div className="pila" style={{ gap: 20 }}>
              <div className="tarjeta fila" style={{ gap: 16 }}>
                <div className="avatar" style={{ width: 56, height: 56, fontSize: 18 }}>{iniciales(nombre)}</div>
                <div className="crece">
                  <h1 style={{ fontSize: 20, fontWeight: 800 }}>{nombre}</h1>
                  <div className="fila texto-suave texto-chico" style={{ gap: 6, marginTop: 2 }}>
                    <span style={{ color: 'var(--verde-500)', display: 'flex' }}><Icono nombre="universidad" tamano={16} /></span>
                    {s.estudianteUniversidad ?? tr('Universidad no indicada')}
                  </div>
                </div>
                <EtiquetaEstado estado={s.estado} />
              </div>

              <section>
                <h2 className="titulo-seccion">{tr('Inmueble solicitado')}</h2>
                <ItemLista enlace={`/inmuebles/${s.inmuebleId}`} foto={s.inmuebleFoto}
                  titulo={s.inmuebleTitulo ?? tr('Inmueble #{0}', { 0: s.inmuebleId })} precio={s.inmueblePrecio} />
              </section>

              <div className="tarjeta">
                <ListaDatos filas={[
                  { etiqueta: tr('Solicitud'), valor: `#${s.id}` },
                  { etiqueta: tr('Recibida'), valor: fecha(s.fecha) },
                  { etiqueta: tr('Estado'), valor: <EtiquetaEstado estado={s.estado} /> },
                ]} />
              </div>

              {s.estado === 'pendiente' && (
                <>
                  <Aviso>
                    {tr('Al aprobar eliges la fecha de inicio. Se crea la reserva y luego inicias el pago para que el estudiante pague el primer mes desde su cuenta.')}</Aviso>
                  <div className="dos-columnas">
                    <BotonAccion variante="secundario" accion={() => rechazar(s)}>{tr('Rechazar')}</BotonAccion>
                    <button className="boton boton-primario" onClick={() => setAprobando(true)}>{tr('Aprobar')}</button>
                  </div>
                </>
              )}
              {s.estado === 'aprobada' && (
                <>
                  <Aviso tipo="exito">{tr('Solicitud aprobada. Gestiona la reserva y el pago.')}</Aviso>
                  <Link to={`/reservas/${s.id}`} className="boton boton-primario boton-bloque">
                    <Icono nombre="recibo" tamano={18} /> {tr('Ver reserva y pago')}</Link>
                </>
              )}

              {aprobando && (
                <ModalAprobar nombre={nombre} alCerrar={() => setAprobando(false)} alAprobar={(f) => aprobar(s, f)} />
              )}
            </div>
          );
        }}
      </VistaCarga>
    </div>
  );
}

function ModalAprobar({
  nombre, alCerrar, alAprobar,
}: { nombre: string; alCerrar: () => void; alAprobar: (fecha: string) => Promise<void> }) {
  const [valor, setValor] = useState(fechaInput(7));
  const minimo = fechaInput(0);
  const maximo = fechaInput(365);
  const valida = valor >= minimo && valor <= maximo;

  return (
    <div className="fondo-modal" onClick={alCerrar}>
      <div className="modal" role="dialog" aria-modal="true" onClick={(e) => e.stopPropagation()}>
        <h2>{tr('Aprobar solicitud')}</h2>
        <p className="texto-suave" style={{ margin: 0 }}>
          {tr('Elige desde cuándo empieza el arriendo de')}{' '}{nombre}.
        </p>
        <div className="campo">
          <label htmlFor="fecha-inicio">{tr('Fecha de inicio')}</label>
          <input id="fecha-inicio" type="date" className="entrada" value={valor} min={minimo} max={maximo}
            onChange={(e) => setValor(e.target.value)} />
          {!valida && <span className="error-campo">{tr('Elige una fecha entre hoy y un año.')}</span>}
        </div>
        <div className="acciones-modal">
          <button className="boton boton-texto" style={{ color: 'var(--n600)' }} onClick={alCerrar}>{tr('Cancelar')}</button>
          <BotonAccion chico deshabilitado={!valida} accion={() => alAprobar(valor)}>{tr('Aprobar')}</BotonAccion>
        </div>
      </div>
    </div>
  );
}
