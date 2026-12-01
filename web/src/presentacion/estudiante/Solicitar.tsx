import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useCarga } from '../../aplicacion/useCarga';
import type { Inmueble } from '../../dominio/modelos';
import { pesos } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { BotonAccion, ItemLista, Pasos, VistaCarga, Volver } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** E09 · Confirmar solicitud y E10 · Solicitud enviada. */
export function Solicitar() {
  const { id } = useParams();
  const { inmuebles } = useDependencias();
  const carga = useCarga(() => inmuebles.detalle(Number(id)), [id, inmuebles]);
  return (
    <div style={{ maxWidth: 680, margin: '0 auto' }}>
      <VistaCarga carga={carga}>{(i) => <Formulario inmueble={i} />}</VistaCarga>
    </div>
  );
}

function Formulario({ inmueble: i }: { inmueble: Inmueble }) {
  const { solicitudes } = useDependencias();
  const avisos = useAvisos();
  const [marcados, setMarcados] = useState<boolean[]>(() => i.requisitos.map(() => false));
  const [acepto, setAcepto] = useState(false);
  const [enviada, setEnviada] = useState(false);
  const listo = acepto && marcados.every(Boolean);

  const enviar = async () => {
    try {
      await solicitudes.crear(i.id);
      setEnviada(true);
    } catch (e) {
      avisos.error(e);
    }
  };

  if (enviada) {
    return (
      <div className="tarjeta centro" style={{ padding: 48 }}>
        <div className="circulo-icono" style={{ background: 'var(--verde-50)', color: 'var(--verde-600)' }}>
          <Icono nombre="check" tamano={40} grosor={3} />
        </div>
        <h1 className="titulo-pagina">{tr('¡Solicitud enviada!')}</h1>
        <p className="texto-suave" style={{ margin: 0, maxWidth: 440 }}>
          {tr('Le avisamos al arrendador de “')}{i.titulo}{tr('”. Revisa su respuesta en Mis solicitudes.')}</p>
        <div className="fila envolver" style={{ marginTop: 16, justifyContent: 'center' }}>
          <Link to="/mis-solicitudes" className="boton boton-primario">{tr('Ver mis solicitudes')}</Link>
          <Link to="/buscar" className="boton boton-secundario">{tr('Seguir buscando')}</Link>
        </div>
      </div>
    );
  }

  return (
    <>
      <Volver a={`/inmuebles/${i.id}`} />
      <h1 className="titulo-pagina" style={{ marginBottom: 20 }}>{tr('Solicitar inmueble')}</h1>
      <div className="pila" style={{ gap: 20 }}>
        <ItemLista foto={i.fotos[0]?.url ?? null} titulo={i.titulo} subtitulo={i.barrio} precio={i.precio} />

        {i.requisitos.length > 0 && (
          <section className="tarjeta">
            <h2 className="titulo-seccion">{tr('Confirma que cumples los requisitos')}</h2>
            {i.requisitos.map((r, k) => (
              <label key={r} className="casilla">
                <input type="checkbox" checked={marcados[k]}
                  onChange={(e) => setMarcados((m) => m.map((x, j) => (j === k ? e.target.checked : x)))} />
                <span>{r}</span>
              </label>
            ))}
          </section>
        )}

        <section className="tarjeta">
          <h2 className="titulo-seccion">{tr('¿Qué pasa después?')}</h2>
          <Pasos
            pasos={[
              { titulo: tr('Envías la solicitud'), detalle: tr('El arrendador recibe tu nombre y universidad'), hecho: true },
              { titulo: tr('El arrendador la revisa'), detalle: tr('Puede aprobarla o rechazarla'), hecho: false },
              { titulo: tr('Pagas el primer mes'), detalle: tr('En línea, con Stripe'), hecho: false },
              { titulo: tr('Reserva confirmada'), detalle: tr('¡Listo para mudarte!'), hecho: false },
            ]}
          />
        </section>

        <label className="casilla">
          <input type="checkbox" checked={acepto} onChange={(e) => setAcepto(e.target.checked)} />
          <span className="texto-suave">{tr('Autorizo compartir mi nombre y universidad con el arrendador')}</span>
        </label>

        <BotonAccion bloque deshabilitado={!listo} accion={enviar}>
          {tr('Enviar solicitud ·')}{' '}{pesos(i.precio)}{tr('/mes')}</BotonAccion>
      </div>
    </>
  );
}
