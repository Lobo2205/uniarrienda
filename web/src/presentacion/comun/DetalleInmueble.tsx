import { useEffect, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useUsuario } from '../../aplicacion/sesion';
import { useCarga } from '../../aplicacion/useCarga';
import type { Foto as TFoto, Inmueble } from '../../dominio/modelos';
import { iniciales, pesos, tipoInmueble } from '../../nucleo/formato';
import { Aviso, Foto, VistaCarga, Volver } from '../componentes/comunes';
import { Icono, type NombreIcono } from '../componentes/Icono';
import { MapaVista } from '../componentes/Mapa';

import { tr } from '../../nucleo/i18n';
/** E04–E08 · Detalle del inmueble: galería, especificaciones, requisitos, mapa y anfitrión. */
export function DetalleInmueble() {
  const { id } = useParams();
  const { inmuebles } = useDependencias();
  const carga = useCarga(() => inmuebles.detalle(Number(id)), [id, inmuebles]);
  return (
    <>
      <Volver />
      <VistaCarga carga={carga}>{(i) => <Contenido inmueble={i} />}</VistaCarga>
    </>
  );
}

function Contenido({ inmueble: i }: { inmueble: Inmueble }) {
  const usuario = useUsuario();
  const esEstudiante = usuario.rol === 'estudiante';
  const esDueno = usuario.id === i.arrendadorId;
  const e = i.especificaciones;
  const [visor, setVisor] = useState<number | null>(null);

  const servicios: [NombreIcono, string, boolean][] = [
    ['cocina', tr('Cocina'), e.cocina],
    ['wifi', tr('Wifi'), e.wifi],
    ['carro', tr('Parqueadero'), e.estacionamiento],
    ['mascota', tr('Mascotas'), e.mascotas],
    ['rayo', tr('Servicios incluidos'), e.serviciosIncluidos],
  ];
  const consultaMapa = i.latitud != null && i.longitud != null ? `${i.latitud},${i.longitud}` : `${i.direccion}, ${i.barrio}, Bogotá`;
  const urlMapa = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(consultaMapa)}`;

  return (
    <>
      <Galeria fotos={i.fotos} alAbrir={setVisor} />
      {visor !== null && <Visor fotos={i.fotos} inicial={visor} alCerrar={() => setVisor(null)} />}

      <div className="dos-paneles">
        <div className="pila" style={{ gap: 28 }}>
          <div>
            <div className="fila envolver" style={{ gap: 8, marginBottom: 10 }}>
              <span className="etiqueta-estado" style={{ background: 'var(--verde-50)', color: 'var(--verde-700)' }}>
                {tipoInmueble(i.tipo)}
              </span>
              {!i.disponible && (
                <span className="etiqueta-estado" style={{ background: 'var(--rojo-50)', color: 'var(--rojo-700)' }}>{tr('No disponible')}</span>
              )}
            </div>
            <h1 className="titulo-pagina">{i.titulo}</h1>
            <div className="fila texto-suave" style={{ gap: 6, marginTop: 6 }}>
              <span style={{ color: 'var(--verde-500)', display: 'flex' }}><Icono nombre="ubicacion" tamano={18} /></span>
              {i.barrio} · {i.direccion}
            </div>
          </div>

          <div className="cajas-datos">
            <div className="caja-dato">
              <Icono nombre="cama" tamano={24} />
              <strong>{e.habitaciones}</strong>
              <span className="texto-suave">{e.habitaciones === 1 ? tr('Habitación') : tr('Habitaciones')}</span>
            </div>
            <div className="caja-dato">
              <Icono nombre="bano" tamano={24} />
              <strong>{e.banos}</strong>
              <span className="texto-suave">{e.banos === 1 ? tr('Baño') : tr('Baños')}</span>
            </div>
          </div>

          <section>
            <h2 className="titulo-seccion">{tr('Descripción')}</h2>
            <p className="texto-suave" style={{ margin: 0, whiteSpace: 'pre-line', lineHeight: 1.65 }}>
              {i.descripcion || tr('Sin descripción.')}
            </p>
          </section>

          <section>
            <h2 className="titulo-seccion">{tr('Qué incluye')}</h2>
            <div className="chips">
              {servicios.map(([icono, texto, si]) => (
                <span key={texto} className={`servicio ${si ? 'si' : 'no'}`}>
                  <Icono nombre={si ? icono : 'prohibido'} tamano={16} /> {texto}
                </span>
              ))}
            </div>
          </section>

          <section>
            <h2 className="titulo-seccion">{tr('Requisitos')}</h2>
            {i.requisitos.length === 0 ? (
              <p className="texto-suave" style={{ margin: 0 }}>{tr('El arrendador no indicó requisitos.')}</p>
            ) : (
              <ul className="pila" style={{ listStyle: 'none', padding: 0, margin: 0, gap: 10 }}>
                {i.requisitos.map((r) => (
                  <li key={r} className="fila" style={{ gap: 10 }}>
                    <span style={{ color: 'var(--verde-500)', display: 'flex' }}><Icono nombre="exito" tamano={18} /></span>
                    {r}
                  </li>
                ))}
              </ul>
            )}
          </section>

          <section>
            <h2 className="titulo-seccion">{tr('Ubicación')}</h2>
            {i.latitud != null && i.longitud != null ? (
              <div className="pila" style={{ gap: 10 }}>
                <MapaVista latitud={i.latitud} longitud={i.longitud} />
                <a href={urlMapa} target="_blank" rel="noreferrer" className="fila texto-suave" style={{ gap: 6, fontSize: 13 }}>
                  <Icono nombre="externo" tamano={14} /> {tr('Abrir en Google Maps ·')}{' '}{i.direccion}, {i.barrio}
                </a>
              </div>
            ) : (
              <a href={urlMapa} target="_blank" rel="noreferrer" className="tarjeta fila" style={{ background: 'var(--verde-50)', borderColor: 'transparent', color: 'var(--verde-700)' }}>
                <Icono nombre="mapa" tamano={28} />
                <div className="crece">
                  <strong style={{ display: 'block' }}>{tr('Ver en Google Maps')}</strong>
                  <span className="texto-chico">{i.direccion}, {i.barrio}</span>
                </div>
                <Icono nombre="externo" tamano={18} />
              </a>
            )}
          </section>
        </div>

        <aside className="panel-lateral pila">
          <div className="tarjeta-accion">
            <div>
              <span className="precio" style={{ fontSize: 30 }}>{pesos(i.precio)}</span>
              <span className="texto-suave"> {tr('/mes')}</span>
            </div>
            {!i.disponible && <Aviso tipo="alerta">{tr('Este inmueble no está disponible en este momento.')}</Aviso>}
            {esEstudiante ? (
              i.disponible ? (
                <Link to={`/inmuebles/${i.id}/solicitar`} className="boton boton-primario boton-bloque">
                  {tr('Solicitar este inmueble')}</Link>
              ) : (
                <button className="boton boton-primario boton-bloque" disabled>{tr('Solicitar este inmueble')}</button>
              )
            ) : (
              <Aviso tipo="info">
                {esDueno
                  ? tr('Así ven los estudiantes tu publicación.')
                  : usuario.rol === 'administrador'
                    ? tr('Vista del administrador · estado: {0}', { 0: i.estado })
                    : tr('Vista previa como arrendador.')}
              </Aviso>
            )}
            <span className="texto-chico texto-suave" style={{ textAlign: 'center' }}>
              {tr('El primer mes se paga en línea con Stripe una vez el arrendador aprueba.')}</span>
          </div>

          {i.anfitrion && (
            <div className="tarjeta fila">
              <div className="avatar">{iniciales(i.anfitrion.nombre)}</div>
              <div className="crece">
                <strong style={{ display: 'block' }}>{i.anfitrion.nombre}</strong>
                <span className="texto-suave texto-chico">{tr('Arrendador')}</span>
              </div>
              {esEstudiante && i.anfitrion.telefono && (
                <a href={`tel:${i.anfitrion.telefono}`} className="boton boton-icono" title={tr('Llamar al {0}', { 0: i.anfitrion.telefono })}>
                  <Icono nombre="telefono" tamano={18} />
                </a>
              )}
            </div>
          )}
        </aside>
      </div>
    </>
  );
}

function Galeria({ fotos, alAbrir }: { fotos: TFoto[]; alAbrir: (k: number) => void }) {
  if (fotos.length === 0) {
    return <div className="galeria una"><div><Foto url={null} /></div></div>;
  }
  const visibles = fotos.slice(0, 3);
  return (
    <div className={`galeria${visibles.length === 1 ? ' una' : ''}`}>
      {visibles.map((f, k) => (
        <button key={f.url + k} onClick={() => alAbrir(k)} aria-label={tr('Ver foto {0}', { 0: k + 1 })}
          style={visibles.length === 2 && k === 1 ? { gridRow: 'span 2' } : undefined}>
          <Foto url={f.url} alt={tr(f.espacio)} />
          <span className="etiqueta-espacio">
            {k === 2 && fotos.length > 3 ? tr('+{0} fotos', { 0: fotos.length - 3 }) : tr(f.espacio)}
          </span>
        </button>
      ))}
    </div>
  );
}

function Visor({ fotos, inicial, alCerrar }: { fotos: TFoto[]; inicial: number; alCerrar: () => void }) {
  const [k, setK] = useState(inicial);
  const mover = (d: number) => setK((x) => (x + d + fotos.length) % fotos.length);

  useEffect(() => {
    const tecla = (e: KeyboardEvent) => {
      if (e.key === 'Escape') alCerrar();
      if (e.key === 'ArrowRight') setK((x) => (x + 1) % fotos.length);
      if (e.key === 'ArrowLeft') setK((x) => (x - 1 + fotos.length) % fotos.length);
    };
    window.addEventListener('keydown', tecla);
    return () => window.removeEventListener('keydown', tecla);
  }, [alCerrar, fotos.length]);

  return (
    <div className="visor" onClick={alCerrar}>
      <img src={fotos[k].url} alt={tr(fotos[k].espacio)} onClick={(e) => e.stopPropagation()} />
      <button className="boton boton-icono" style={{ top: 20, right: 20 }} onClick={alCerrar} aria-label={tr('Cerrar')}>
        <Icono nombre="cerrar" />
      </button>
      {fotos.length > 1 && (
        <>
          <button className="boton boton-icono" style={{ left: 20, top: '50%' }} aria-label={tr('Anterior')}
            onClick={(e) => { e.stopPropagation(); mover(-1); }}>
            <Icono nombre="izquierda" />
          </button>
          <button className="boton boton-icono" style={{ right: 20, top: '50%' }} aria-label={tr('Siguiente')}
            onClick={(e) => { e.stopPropagation(); mover(1); }}>
            <Icono nombre="derecha" />
          </button>
        </>
      )}
      <span style={{ position: 'absolute', bottom: 20, color: 'var(--n0)', fontWeight: 600 }}>
        {k + 1}/{fotos.length} · {tr(fotos[k].espacio)}
      </span>
    </div>
  );
}
