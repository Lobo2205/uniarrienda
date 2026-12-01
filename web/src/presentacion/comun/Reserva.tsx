import { useCallback, useEffect } from 'react';
import { useParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useUsuario } from '../../aplicacion/sesion';
import { useCarga } from '../../aplicacion/useCarga';
import type { ReservaConPago, Solicitud } from '../../dominio/modelos';
import { fecha, pesos } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import {
  Aviso, BotonAccion, EtiquetaEstado, ItemLista, ListaDatos, nombreEstado, Pasos, VistaCarga, Volver,
} from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/**
 * E12–E13 / A15–A16 · Reserva y pago (ambos roles).
 *
 * Flujo V7: el arrendador inicia el pago (crea la sesión en Stripe) y el estudiante paga
 * con "Pagar ahora", que abre Stripe en otra pestaña. Al volver a esta pestaña, o cada pocos
 * segundos mientras el pago está pendiente, la página consulta de nuevo y muestra el estado
 * que dejó el webhook.
 */
export function ReservaPagina() {
  const { idSolicitud } = useParams();
  const usuario = useUsuario();
  const esArrendador = usuario.rol === 'arrendador';
  const { solicitudes } = useDependencias();
  const avisos = useAvisos();
  const idS = Number(idSolicitud);

  const carga = useCarga(async () => {
    const [rp, lista] = await Promise.all([
      solicitudes.reservaPorSolicitud(idS),
      esArrendador ? solicitudes.recibidas() : solicitudes.mias(),
    ]);
    return { rp, solicitud: lista.find((s) => s.id === idS) ?? null };
  }, [idS, esArrendador, solicitudes]);

  const { recargar } = carga;
  const estadoPago = carga.datos?.rp.pago.estado;

  // Recarga al volver a la pestaña (después de pagar en Stripe).
  useEffect(() => {
    const alVolver = () => {
      if (document.visibilityState === 'visible') void recargar();
    };
    document.addEventListener('visibilitychange', alVolver);
    window.addEventListener('focus', alVolver);
    return () => {
      document.removeEventListener('visibilitychange', alVolver);
      window.removeEventListener('focus', alVolver);
    };
  }, [recargar]);

  // Mientras el pago está pendiente, consulta cada 5 s para enterarse del webhook.
  useEffect(() => {
    if (estadoPago !== 'pendiente' && estadoPago !== 'confirmando') return;
    const t = setInterval(() => {
      if (document.visibilityState === 'visible') void recargar();
    }, 5000);
    return () => clearInterval(t);
  }, [estadoPago, recargar]);

  const iniciarPago = useCallback(async (idReserva: number) => {
    try {
      await solicitudes.iniciarPago(idReserva);
      avisos.ok(tr('Pago iniciado. El estudiante ya puede pagar desde su cuenta.'));
      await recargar();
    } catch (e) {
      avisos.error(e);
    }
  }, [solicitudes, avisos, recargar]);

  const cancelar = useCallback(async (idReserva: number) => {
    const si = await avisos.confirmar({
      titulo: tr('Cancelar reserva'),
      mensaje: tr('La reserva quedará cancelada y no se podrá pagar. ¿Continuar?'),
      si: tr('Cancelar reserva'),
      peligro: true,
    });
    if (!si) return;
    try {
      await solicitudes.cancelarReserva(idReserva);
      avisos.ok(tr('Reserva cancelada'));
      await recargar();
    } catch (e) {
      avisos.error(e);
    }
  }, [solicitudes, avisos, recargar]);

  return (
    <div style={{ maxWidth: 960, margin: '0 auto' }}>
      <Volver a={esArrendador ? `/solicitudes/${idS}` : `/mis-solicitudes/${idS}`} />
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Reserva')}</h1>
          <p className="subtitulo-pagina">{tr('Solicitud #')}{idS}</p>
        </div>
        <button className="boton boton-secundario boton-chico" onClick={() => void recargar()}>
          <Icono nombre="refrescar" tamano={16} /> {tr('Actualizar')}</button>
      </div>
      <VistaCarga carga={carga}>
        {({ rp, solicitud }) => (
          <Detalle rp={rp} solicitud={solicitud} esArrendador={esArrendador} alIniciar={iniciarPago} alCancelar={cancelar} />
        )}
      </VistaCarga>
    </div>
  );
}

function Detalle({
  rp, solicitud: s, esArrendador, alIniciar, alCancelar,
}: {
  rp: ReservaConPago;
  solicitud: Solicitud | null;
  esArrendador: boolean;
  alIniciar: (id: number) => Promise<void>;
  alCancelar: (id: number) => Promise<void>;
}) {
  const { reserva: r, pago: p, urlPago } = rp;
  const confirmada = r.estado === 'confirmada';
  const activa = r.estado === 'activa';

  let aviso;
  if (confirmada) {
    aviso = <Aviso tipo="exito">{tr('¡Pago aprobado! La reserva está confirmada y el inmueble quedó como no disponible.')}</Aviso>;
  } else if (r.estado === 'cancelada') {
    aviso = <Aviso tipo="neutro">{tr('Esta reserva fue cancelada.')}</Aviso>;
  } else if (p.estado === 'rechazado') {
    aviso = (
      <Aviso tipo="error">
        {tr('El pago fue rechazado o expiró.')}{' '}{esArrendador ? tr('Puedes iniciarlo de nuevo.') : tr('Pide al arrendador que lo inicie de nuevo.')}
      </Aviso>
    );
  } else if (p.estado === 'pendiente' || p.estado === 'confirmando') {
    aviso = (
      <Aviso tipo="info">
        {esArrendador
          ? tr('Pago iniciado. Esperando a que el estudiante pague.')
          : tr('Ya puedes pagar. Stripe se abre en otra pestaña; al terminar vuelve aquí y el estado se actualiza solo.')}
      </Aviso>
    );
  } else {
    aviso = (
      <Aviso tipo="alerta">
        {esArrendador
          ? tr('Inicia el pago para que el estudiante pueda pagar el primer mes desde su cuenta.')
          : tr('Tu solicitud fue aprobada. Espera a que el arrendador inicie el pago.')}
      </Aviso>
    );
  }

  return (
    <div className="dos-paneles">
      <div className="pila" style={{ gap: 20 }}>
        <ItemLista
          foto={s?.inmuebleFoto ?? null}
          titulo={s?.inmuebleTitulo ?? tr('Inmueble #{0}', { 0: r.inmuebleId })}
          subtitulo={esArrendador ? s?.estudianteNombre ?? tr('Estudiante') : tr('Reserva #{0}', { 0: r.id })}
          derecha={<EtiquetaEstado estado={r.estado} />}
        />
        {aviso}
        <section className="tarjeta">
          <h2 className="titulo-seccion">{tr('Resumen')}</h2>
          <ListaDatos
            filas={[
              { etiqueta: tr('Fecha de inicio'), valor: fecha(r.fechaInicio) },
              { etiqueta: tr('Estado del pago'), valor: <EtiquetaEstado estado={p.estado} /> },
              { etiqueta: tr('Pasarela'), valor: p.pasarela || '—' },
              ...(p.fechaPago ? [{ etiqueta: tr('Fecha de pago'), valor: fecha(p.fechaPago) }] : []),
              { etiqueta: tr('Total primer mes'), valor: pesos(r.monto), resaltar: true },
            ]}
          />
        </section>
      </div>

      <aside className="panel-lateral pila">
        <section className="tarjeta">
          <h2 className="titulo-seccion">{tr('Progreso')}</h2>
          <Pasos
            pasos={[
              { titulo: tr('Solicitud aprobada'), detalle: fecha(r.fechaCreacion), hecho: true },
              { titulo: tr('Pago iniciado'), detalle: tr('Lo inicia el arrendador'), hecho: p.estado !== 'sin_iniciar' },
              { titulo: tr('Pago aprobado'), detalle: tr('Stripe · {0}', { 0: nombreEstado(p.estado) }), hecho: p.estado === 'aprobado' },
              { titulo: tr('Reserva confirmada'), detalle: tr('Listo para mudarse'), hecho: confirmada },
            ]}
          />
        </section>

        {activa && (
          <div className="pila" style={{ gap: 8 }}>
            {esArrendador && (p.estado === 'sin_iniciar' || p.estado === 'rechazado') && (
              <BotonAccion bloque accion={() => alIniciar(r.id)}>
                <Icono nombre="tarjeta" tamano={18} /> {tr('Iniciar pago')}</BotonAccion>
            )}
            {!esArrendador && urlPago && (
              <a href={urlPago} target="_blank" rel="noreferrer" className="boton boton-primario boton-bloque">
                <Icono nombre="tarjeta" tamano={18} /> {tr('Pagar ahora ·')}{' '}{pesos(r.monto)}
              </a>
            )}
            <BotonAccion variante="peligro" accion={() => alCancelar(r.id)}>{tr('Cancelar reserva')}</BotonAccion>
          </div>
        )}
      </aside>
    </div>
  );
}
