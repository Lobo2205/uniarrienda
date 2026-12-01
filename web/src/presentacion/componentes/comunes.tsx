import { useState, type ReactNode } from 'react';
import { Link } from 'react-router-dom';
import { textoError } from '../../dominio/errores';
import type { Inmueble } from '../../dominio/modelos';
import { pesos, tipoInmueble } from '../../nucleo/formato';
import type { Carga } from '../../aplicacion/useCarga';
import type { Paginado } from '../../aplicacion/usePaginado';
import { Icono, type NombreIcono } from './Icono';

import { tr } from '../../nucleo/i18n';
// ---------------------------------------------------------------------------
// Carga asíncrona: muestra cargando / error con reintento / contenido.
// ---------------------------------------------------------------------------
export function VistaCarga<T>({ carga, children }: { carga: Carga<T>; children: (datos: T) => ReactNode }) {
  if (carga.datos === null && carga.error) {
    return <VistaError mensaje={textoError(carga.error)} alReintentar={carga.recargar} />;
  }
  if (carga.datos === null) return <Cargando />;
  return <>{children(carga.datos)}</>;
}

/** Pie de un listado paginado: cuántos se muestran y el botón para traer más. */
export function VerMas<T>({ paginado }: { paginado: Paginado<T> }) {
  if (!paginado.datos || paginado.datos.total === 0) return null;
  const { elementos, total } = paginado.datos;
  return (
    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 10, padding: '20px 0 4px' }}>
      <span className="texto-suave texto-chico">{tr('Mostrando')}{' '}{elementos.length} {tr('de')}{' '}{total}</span>
      {paginado.hayMas && (
        <button className="boton boton-secundario" disabled={paginado.cargandoMas} onClick={() => void paginado.verMas()}>
          {paginado.cargandoMas ? tr('Cargando…') : tr('Ver más')}
        </button>
      )}
      {paginado.errorMas !== null && (
        <span className="texto-chico" style={{ color: 'var(--rojo-700)' }}>{textoError(paginado.errorMas)}</span>
      )}
    </div>
  );
}

export function Cargando({ texto }: { texto?: string }) {
  return (
    <div className="centro">
      <div className="cargador" />
      {texto && <span className="texto-suave">{texto}</span>}
    </div>
  );
}

export function VistaError({ mensaje, alReintentar }: { mensaje: string; alReintentar: () => void }) {
  return (
    <div className="centro">
      <div className="circulo-icono" style={{ background: 'var(--rojo-50)', color: 'var(--rojo-700)' }}>
        <Icono nombre="sinConexion" tamano={36} />
      </div>
      <h3>{tr('Algo salió mal')}</h3>
      <p className="texto-suave" style={{ margin: 0, maxWidth: 420 }}>{mensaje}</p>
      <button className="boton boton-secundario" style={{ marginTop: 12 }} onClick={alReintentar}>
        <Icono nombre="refrescar" tamano={18} /> {tr('Reintentar')}</button>
    </div>
  );
}

export function EstadoVacio({
  icono, titulo, mensaje, accion,
}: { icono: NombreIcono; titulo: string; mensaje: string; accion?: ReactNode }) {
  return (
    <div className="centro">
      <div className="circulo-icono" style={{ background: 'var(--verde-50)', color: 'var(--verde-500)' }}>
        <Icono nombre={icono} tamano={36} />
      </div>
      <h3>{titulo}</h3>
      <p className="texto-suave" style={{ margin: 0, maxWidth: 420 }}>{mensaje}</p>
      {accion && <div style={{ marginTop: 12 }}>{accion}</div>}
    </div>
  );
}

// ---------------------------------------------------------------------------
// Imagen con recuadro de respaldo.
// ---------------------------------------------------------------------------
export function Foto({ url, alt = '' }: { url: string | null | undefined; alt?: string }) {
  const [fallo, setFallo] = useState(false);
  if (!url || fallo) {
    return (
      <div className="foto-vacia">
        <Icono nombre="imagen" tamano={28} />
      </div>
    );
  }
  return <img className="foto" src={url} alt={alt} loading="lazy" onError={() => setFallo(true)} />;
}

// ---------------------------------------------------------------------------
// Tarjeta de inmueble.
// ---------------------------------------------------------------------------
export function TarjetaInmueble({ inmueble, pie, enlace }: { inmueble: Inmueble; pie?: ReactNode; enlace?: string }) {
  const i = inmueble;
  const e = i.especificaciones;
  const destino = enlace ?? `/inmuebles/${i.id}`;
  const contenido = (
    <>
      <div className="foto-tarjeta">
        <Foto url={i.fotos[0]?.url} alt={i.titulo} />
        <span className="pastilla-foto" style={{ left: 12, background: 'var(--n0)' }}>
          {tipoInmueble(i.tipo)}
        </span>
        {!i.disponible && (
          <span className="pastilla-foto" style={{ right: 12, background: 'var(--rojo-50)', color: 'var(--rojo-700)' }}>
            {tr('No disponible')}</span>
        )}
      </div>
      <div className="cuerpo-tarjeta">
        <h3 className="recortar">{i.titulo}</h3>
        <div className="fila texto-suave texto-chico" style={{ gap: 4 }}>
          <span style={{ color: 'var(--verde-500)', display: 'flex' }}>
            <Icono nombre="ubicacion" tamano={15} />
          </span>
          <span className="recortar">{i.barrio}</span>
        </div>
        <div className="fila-espacio" style={{ marginTop: 6 }}>
          <span style={{ whiteSpace: 'nowrap' }}>
            <span className="precio" style={{ fontSize: 18 }}>{pesos(i.precio)}</span>
            <span className="texto-suave texto-chico"> {tr('/mes')}</span>
          </span>
          <span className="datos-mini">
            <span><Icono nombre="cama" tamano={15} />{e.habitaciones}</span>
            <span><Icono nombre="bano" tamano={15} />{e.banos}</span>
            {e.wifi && <span title={tr('Wifi')}><Icono nombre="wifi" tamano={15} /></span>}
          </span>
        </div>
      </div>
    </>
  );
  if (pie) {
    return (
      <div className="tarjeta-inmueble">
        <Link to={destino} className="enlace-foto" style={{ color: 'inherit' }}>{contenido}</Link>
        <div className="pie-tarjeta">{pie}</div>
      </div>
    );
  }
  return <Link to={destino} className="tarjeta-inmueble">{contenido}</Link>;
}

// ---------------------------------------------------------------------------
// Etiquetas, avisos, chips.
// ---------------------------------------------------------------------------
const ESTILOS_ESTADO: Record<string, [string, string, string]> = {
  pendiente: ['Pendiente', 'var(--amarillo-50)', 'var(--ambar-700)'],
  aprobada: ['Aprobada', 'var(--verde-50)', 'var(--verde-700)'],
  rechazada: ['Rechazada', 'var(--rojo-50)', 'var(--rojo-700)'],
  cancelada: ['Cancelada', 'var(--n100)', 'var(--n600)'],
  activa: ['Activa', 'var(--azul-50)', 'var(--azul-700)'],
  confirmada: ['Confirmada', 'var(--verde-50)', 'var(--verde-700)'],
  sin_iniciar: ['Sin iniciar', 'var(--n100)', 'var(--n600)'],
  confirmando: ['Confirmando', 'var(--azul-50)', 'var(--azul-700)'],
  aprobado: ['Aprobado', 'var(--verde-50)', 'var(--verde-700)'],
  rechazado: ['Rechazado', 'var(--rojo-50)', 'var(--rojo-700)'],
  publicado: ['Publicado', 'var(--verde-50)', 'var(--verde-700)'],
  suspendido: ['Suspendido', 'var(--rojo-50)', 'var(--rojo-700)'],
  eliminado: ['Eliminado', 'var(--n100)', 'var(--n600)'],
  estudiante: ['Estudiante', 'var(--azul-50)', 'var(--azul-700)'],
  arrendador: ['Arrendador', 'var(--verde-50)', 'var(--verde-700)'],
  administrador: ['Administrador', 'var(--amarillo-50)', 'var(--ambar-700)'],
};

export const nombreEstado = (estado: string) => tr(ESTILOS_ESTADO[estado]?.[0] ?? estado);

export function EtiquetaEstado({ estado }: { estado: string }) {
  const [texto, fondo, color] = ESTILOS_ESTADO[estado] ?? [estado, 'var(--n100)', 'var(--n600)'];
  return <span className="etiqueta-estado" style={{ background: fondo, color }}>{tr(texto)}</span>;
}

type TipoAviso = 'info' | 'alerta' | 'exito' | 'error' | 'neutro';
const ICONO_AVISO: Record<TipoAviso, NombreIcono> = {
  info: 'info', alerta: 'reloj', exito: 'exito', error: 'alerta', neutro: 'prohibido',
};

export function Aviso({ tipo = 'info', children }: { tipo?: TipoAviso; children: ReactNode }) {
  return (
    <div className={`aviso aviso-${tipo}`}>
      <Icono nombre={ICONO_AVISO[tipo]} tamano={20} />
      <div>{children}</div>
    </div>
  );
}

export function Chip({
  activo = false, onClick, children, icono,
}: { activo?: boolean; onClick: () => void; children: ReactNode; icono?: NombreIcono }) {
  return (
    <button type="button" className={`chip${activo ? ' activo' : ''}`} onClick={onClick} aria-pressed={activo}>
      {icono && <Icono nombre={icono} tamano={15} />}
      {children}
    </button>
  );
}

export function Interruptor({
  activo, onCambio, deshabilitado, etiqueta,
}: { activo: boolean; onCambio: (v: boolean) => void; deshabilitado?: boolean; etiqueta: string }) {
  return (
    <label className="interruptor" title={etiqueta}>
      <input
        type="checkbox"
        checked={activo}
        disabled={deshabilitado}
        aria-label={etiqueta}
        onChange={(e) => onCambio(e.target.checked)}
      />
      <span />
    </label>
  );
}

export function Pasos({ pasos }: { pasos: { titulo: string; detalle: string; hecho: boolean }[] }) {
  return (
    <ol className="pasos">
      {pasos.map((p) => (
        <li key={p.titulo} className={`paso${p.hecho ? ' hecho' : ''}`}>
          <span className="punto-paso">{p.hecho && <Icono nombre="check" tamano={14} grosor={3} />}</span>
          <div>
            <strong>{p.titulo}</strong>
            <span className="texto-suave texto-chico">{p.detalle}</span>
          </div>
        </li>
      ))}
    </ol>
  );
}

export function ListaDatos({ filas }: { filas: { etiqueta: string; valor: ReactNode; resaltar?: boolean }[] }) {
  return (
    <dl className="lista-datos" style={{ margin: 0 }}>
      {filas.map((f) => (
        <div key={f.etiqueta} className={f.resaltar ? 'resaltado' : undefined}>
          <dt>{f.etiqueta}</dt>
          <dd>{f.valor}</dd>
        </div>
      ))}
    </dl>
  );
}

/** Fila de lista con miniatura (solicitudes). */
export function ItemLista({
  foto, titulo, subtitulo, precio, derecha, enlace,
}: {
  foto: string | null;
  titulo: string;
  subtitulo?: string | null;
  precio?: number | null;
  derecha?: ReactNode;
  enlace?: string;
}) {
  const contenido = (
    <>
      <div className="miniatura"><Foto url={foto} /></div>
      <div className="crece">
        <strong className="recortar" style={{ display: 'block' }}>{titulo}</strong>
        {subtitulo && <div className="texto-suave texto-chico recortar">{subtitulo}</div>}
        {precio != null && <div className="precio texto-chico">{pesos(precio)} {tr('/mes')}</div>}
      </div>
      {derecha}
      {enlace && <span style={{ color: 'var(--n400)', display: 'flex' }}><Icono nombre="derecha" /></span>}
    </>
  );
  return enlace ? <Link to={enlace} className="item-lista">{contenido}</Link> : <div className="item-lista">{contenido}</div>;
}

/** Botón que ejecuta una acción asíncrona y se bloquea mientras termina (evita dobles envíos). */
export function BotonAccion({
  accion, children, variante = 'primario', bloque, deshabilitado, chico, tipo = 'button',
}: {
  accion?: () => Promise<unknown> | void;
  children: ReactNode;
  variante?: 'primario' | 'secundario' | 'texto' | 'peligro';
  bloque?: boolean;
  deshabilitado?: boolean;
  chico?: boolean;
  tipo?: 'button' | 'submit';
}) {
  const [ocupado, setOcupado] = useState(false);
  const clic = async () => {
    if (!accion) return;
    setOcupado(true);
    try {
      await accion();
    } finally {
      setOcupado(false);
    }
  };
  const clases = ['boton', `boton-${variante}`, bloque && 'boton-bloque', chico && 'boton-chico'].filter(Boolean).join(' ');
  return (
    <button type={tipo} className={clases} disabled={deshabilitado || ocupado} onClick={tipo === 'submit' ? undefined : clic}>
      {ocupado ? <span className="girando" /> : children}
    </button>
  );
}

export function Volver({ a, texto = tr('Volver') }: { a?: string; texto?: string }) {
  if (a) {
    return (
      <Link to={a} className="volver">
        <Icono nombre="atras" tamano={18} /> {texto}
      </Link>
    );
  }
  return (
    <button type="button" className="volver" onClick={() => history.back()}>
      <Icono nombre="atras" tamano={18} /> {texto}
    </button>
  );
}
