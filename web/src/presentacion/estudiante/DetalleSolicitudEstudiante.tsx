import { Link, useParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useCarga } from '../../aplicacion/useCarga';
import { ErrorApi } from '../../dominio/errores';
import type { Solicitud } from '../../dominio/modelos';
import { fecha } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { BotonAccion, EtiquetaEstado, ItemLista, Pasos, VistaCarga, Volver } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
const TEXTOS: Record<string, [string, string]> = {
  pendiente: ['Esperando respuesta', 'El arrendador está revisando tu solicitud.'],
  aprobada: ['¡Solicitud aprobada!', 'Revisa tu reserva y paga el primer mes para confirmarla.'],
  rechazada: ['Solicitud rechazada', 'El arrendador no aceptó esta solicitud. Sigue buscando otras opciones.'],
  cancelada: ['Solicitud cancelada', 'Cancelaste esta solicitud.'],
};

/** E11 (detalle) · Pendiente → se puede cancelar. Aprobada → ir a la reserva para pagar. */
export function DetalleSolicitudEstudiante() {
  const { id } = useParams();
  const { solicitudes } = useDependencias();
  const avisos = useAvisos();
  const carga = useCarga(async () => {
    const s = (await solicitudes.mias()).find((x) => x.id === Number(id));
    if (!s) throw new ErrorApi('No encontramos esta solicitud.', 404);
    return s;
  }, [id, solicitudes]);

  const cancelar = async (s: Solicitud) => {
    const si = await avisos.confirmar({
      titulo: tr('Cancelar solicitud'),
      mensaje: tr('El arrendador ya no podrá aprobarla. ¿Continuar?'),
      si: tr('Cancelar solicitud'),
      peligro: true,
    });
    if (!si) return;
    try {
      await solicitudes.cancelar(s.id);
      avisos.ok(tr('Solicitud cancelada'));
      await carga.recargar();
    } catch (e) {
      avisos.error(e);
    }
  };

  return (
    <div style={{ maxWidth: 720, margin: '0 auto' }}>
      <Volver a="/mis-solicitudes" texto={tr('Mis solicitudes')} />
      <VistaCarga carga={carga}>
        {(s) => {
          const [titulo, detalle] = (TEXTOS[s.estado] ?? [s.estado, '']).map((x) => tr(x));
          return (
            <div className="pila" style={{ gap: 20 }}>
              <ItemLista enlace={`/inmuebles/${s.inmuebleId}`} foto={s.inmuebleFoto}
                titulo={s.inmuebleTitulo ?? tr('Inmueble #{0}', { 0: s.inmuebleId })} precio={s.inmueblePrecio} />
              <div className="tarjeta pila" style={{ gap: 6 }}>
                <div className="fila-espacio">
                  <h1 style={{ fontSize: 22, fontWeight: 800 }}>{titulo}</h1>
                  <EtiquetaEstado estado={s.estado} />
                </div>
                <p className="texto-suave" style={{ margin: 0 }}>{detalle}</p>
              </div>
              <section className="tarjeta">
                <h2 className="titulo-seccion">{tr('Progreso · Solicitud #')}{s.id}</h2>
                <Pasos
                  pasos={[
                    { titulo: tr('Solicitud enviada'), detalle: fecha(s.fecha), hecho: true },
                    {
                      titulo: s.estado === 'rechazada' ? tr('Rechazada') : tr('Aprobada por el arrendador'),
                      detalle: s.estado === 'pendiente' ? tr('Pendiente') : s.estado === 'cancelada' ? tr('No aplica') : tr('Respondida'),
                      hecho: s.estado === 'aprobada' || s.estado === 'rechazada',
                    },
                    {
                      titulo: tr('Pago del primer mes'),
                      detalle: s.estado === 'aprobada' ? tr('Disponible en la reserva') : tr('Después de la aprobación'),
                      hecho: false,
                    },
                  ]}
                />
              </section>
              {s.estado === 'pendiente' && (
                <BotonAccion variante="secundario" accion={() => cancelar(s)}>{tr('Cancelar solicitud')}</BotonAccion>
              )}
              {s.estado === 'aprobada' && (
                <Link to={`/reservas/${s.id}`} className="boton boton-primario boton-bloque">
                  <Icono nombre="recibo" tamano={18} /> {tr('Ver reserva y pagar')}</Link>
              )}
            </div>
          );
        }}
      </VistaCarga>
    </div>
  );
}
