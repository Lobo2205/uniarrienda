import { useRef, useState, type DragEvent } from 'react';
import { useNavigate } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import {
  nuevoInmuebleVacio, type DescripcionIA, type Especificaciones, type NuevoInmueble, type TipoInmueble,
} from '../../dominio/modelos';
import { pesos, TIPOS_INMUEBLE, tipoInmueble } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { Aviso, BotonAccion, Chip, Foto, Interruptor, ListaDatos, Volver } from '../componentes/comunes';
import { Icono, type NombreIcono } from '../componentes/Icono';
import { MapaPicker } from '../componentes/Mapa';

import { tr } from '../../nucleo/i18n';
const PASOS = ['Fotos', 'Datos básicos', 'Ubicación', 'Especificaciones', 'Requisitos', 'Revisión'];
const ESPACIOS = ['habitación', 'baño', 'cocina', 'sala', 'fachada', 'general'];
const SUGERIDOS = ['Carné estudiantil vigente', 'Codeudor', 'Depósito de un mes', 'Contrato mínimo de 6 meses', 'No fumar'];
const TIPOS_PERMITIDOS = ['image/jpeg', 'image/png', 'image/webp'];

/** A04–A09 · Asistente para publicar: Fotos → Datos → Ubicación → Especificaciones → Requisitos → Revisión. */
export function Publicar() {
  const { inmuebles } = useDependencias();
  const avisos = useAvisos();
  const navegar = useNavigate();
  const [d, setD] = useState<NuevoInmueble>(nuevoInmuebleVacio);
  const [paso, setPaso] = useState(0);
  const [maximo, setMaximo] = useState(0); // último paso alcanzado (para navegar por la lista lateral)
  const [intentado, setIntentado] = useState(false);

  // Acepta un objeto parcial o una función (para cambios que dependen del estado más reciente).
  const cambiar: Cambiar = (c) => setD((x) => ({ ...x, ...(typeof c === 'function' ? c(x) : c) }));

  const errorPaso = (k: number): string | null => {
    if (k === 0 && d.fotos.length === 0) return tr('Agrega al menos una foto');
    if (k === 1) {
      if (d.titulo.trim().length < 3) return tr('El título necesita mínimo 3 caracteres');
      if (!(d.precio > 0)) return tr('Escribe un precio mayor a 0');
    }
    if (k === 2) {
      if (d.barrio.trim().length < 2) return tr('Escribe el barrio');
      if (d.direccion.trim().length < 3) return tr('Escribe la dirección');
    }
    return null;
  };

  const ir = (k: number) => {
    setPaso(k);
    setIntentado(false);
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };

  const siguiente = () => {
    const e = errorPaso(paso);
    if (e) {
      setIntentado(true);
      avisos.error(new Error(e));
      return;
    }
    setMaximo((m) => Math.max(m, paso + 1));
    ir(paso + 1);
  };

  const publicar = async () => {
    try {
      await inmuebles.publicar(d);
      avisos.ok(tr('¡Inmueble publicado!'));
      navegar('/mis-inmuebles');
    } catch (e) {
      avisos.error(e);
    }
  };

  return (
    <>
      <Volver a="/mis-inmuebles" texto={tr('Mis inmuebles')} />
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Publicar inmueble')}</h1>
          <p className="subtitulo-pagina">{tr('Paso')}{' '}{paso + 1} {tr('de')}{' '}{PASOS.length} · {tr(PASOS[paso])}</p>
        </div>
      </div>
      <div className="asistente">
        <ol className="lista-pasos">
          {PASOS.map((t, k) => (
            <li key={t} className={k === paso ? 'actual' : k < maximo ? 'hecho' : undefined}>
              <button type="button" disabled={k > maximo} onClick={() => ir(k)}>
                <span className="numero">{k < maximo && k !== paso ? <Icono nombre="check" tamano={14} grosor={3} /> : k + 1}</span>
                {tr(t)}
              </button>
            </li>
          ))}
        </ol>

        <div className="tarjeta pila" style={{ padding: 28, gap: 20 }}>
          <div className="barra-progreso"><div style={{ width: `${((paso + 1) / PASOS.length) * 100}%` }} /></div>
          {paso === 0 && <PasoFotos d={d} cambiar={cambiar} />}
          {paso === 1 && <PasoDatos d={d} cambiar={cambiar} intentado={intentado} />}
          {paso === 2 && <PasoUbicacion d={d} cambiar={cambiar} intentado={intentado} />}
          {paso === 3 && <PasoEspecificaciones d={d} cambiar={cambiar} />}
          {paso === 4 && <PasoRequisitos d={d} cambiar={cambiar} />}
          {paso === 5 && <PasoRevision d={d} cambiar={cambiar} />}

          <div className="acciones-asistente">
            <button className="boton boton-texto" style={{ color: 'var(--n600)' }}
              onClick={() => (paso === 0 ? navegar('/mis-inmuebles') : ir(paso - 1))}>
              <Icono nombre="atras" tamano={18} /> {paso === 0 ? tr('Cancelar') : tr('Atrás')}
            </button>
            {paso < PASOS.length - 1 ? (
              <button className="boton boton-primario" onClick={siguiente}>
                {tr('Continuar')}{' '}<Icono nombre="derecha" tamano={18} />
              </button>
            ) : (
              <BotonAccion accion={publicar}><Icono nombre="check" tamano={18} /> {tr('Publicar inmueble')}</BotonAccion>
            )}
          </div>
        </div>
      </div>
    </>
  );
}

type Cambio = Partial<NuevoInmueble> | ((actual: NuevoInmueble) => Partial<NuevoInmueble>);
type Cambiar = (c: Cambio) => void;
type PropsPaso = { d: NuevoInmueble; cambiar: Cambiar };

// ---------------------------------------------------------------------------
// Paso 1 · Fotos (A04): subir archivos (clic o arrastrar) o usar fotos de ejemplo.
// ---------------------------------------------------------------------------
function PasoFotos({ d, cambiar }: PropsPaso) {
  const { inmuebles } = useDependencias();
  const avisos = useAvisos();
  const [espacio, setEspacio] = useState('habitación');
  const [subiendo, setSubiendo] = useState(0);
  const [encima, setEncima] = useState(false);
  const entrada = useRef<HTMLInputElement>(null);

  const subir = async (archivos: FileList | File[]) => {
    const lista = Array.from(archivos);
    for (const a of lista) {
      if (!TIPOS_PERMITIDOS.includes(a.type)) {
        avisos.error(new Error(`"${a.name}" no es JPG, PNG o WEBP`));
        continue;
      }
      if (a.size > 5 * 1024 * 1024) {
        avisos.error(new Error(`"${a.name}" supera 5 MB`));
        continue;
      }
      setSubiendo((n) => n + 1);
      try {
        const url = await inmuebles.subirFoto(a);
        cambiar((x) => ({ fotos: [...x.fotos, { url, espacio }] }));
      } catch (e) {
        avisos.error(e);
      } finally {
        setSubiendo((n) => n - 1);
      }
    }
  };

  const soltar = (e: DragEvent) => {
    e.preventDefault();
    setEncima(false);
    if (e.dataTransfer.files.length) void subir(e.dataTransfer.files);
  };

  const ejemplo = () => {
    const semilla = `ua${Math.floor(Math.random() * 99999)}`;
    cambiar({ fotos: [...d.fotos, { url: `https://picsum.photos/seed/${semilla}/800/600`, espacio }] });
  };

  return (
    <>
      <div>
        <h2 style={{ fontSize: 20, fontWeight: 800 }}>{tr('Muestra tu inmueble')}</h2>
        <p className="texto-suave" style={{ margin: '4px 0 0' }}>{tr('La primera foto será la portada. Elige el espacio antes de subirla.')}</p>
      </div>
      <div className="chips">
        {ESPACIOS.map((e) => <Chip key={e} activo={espacio === e} onClick={() => setEspacio(e)}>{tr(e)}</Chip>)}
      </div>
      <div
        className={`zona-subida${encima ? ' encima' : ''}`}
        role="button"
        tabIndex={0}
        onClick={() => entrada.current?.click()}
        onKeyDown={(e) => (e.key === 'Enter' || e.key === ' ') && entrada.current?.click()}
        onDragOver={(e) => { e.preventDefault(); setEncima(true); }}
        onDragLeave={() => setEncima(false)}
        onDrop={soltar}
      >
        {subiendo > 0 ? (
          <div className="pila" style={{ alignItems: 'center', gap: 8 }}>
            <div className="cargador" />
            <span>{tr('Subiendo')}{' '}{subiendo} {subiendo === 1 ? 'foto' : 'fotos'}…</span>
          </div>
        ) : (
          <>
            <Icono nombre="subir" tamano={32} />
            <p style={{ margin: '8px 0 2px', fontWeight: 700 }}>{tr('Arrastra fotos aquí o haz clic para elegirlas')}</p>
            <span className="texto-chico">{tr('JPG, PNG o WEBP · máximo 5 MB · se guardan como “')}{tr(espacio)}”</span>
          </>
        )}
        <input ref={entrada} type="file" accept={TIPOS_PERMITIDOS.join(',')} multiple hidden
          onChange={(e) => { if (e.target.files) void subir(e.target.files); e.target.value = ''; }} />
      </div>
      <button type="button" className="boton boton-texto" style={{ alignSelf: 'flex-start' }} onClick={ejemplo}>
        <Icono nombre="destello" tamano={18} /> {tr('Usar una foto de ejemplo')}</button>
      {d.fotos.length === 0 ? (
        <Aviso>{tr('Aún no has agregado fotos. Necesitas al menos una para publicar.')}</Aviso>
      ) : (
        <div className="rejilla-fotos">
          {d.fotos.map((f, k) => (
            <div key={f.url + k} className="foto-subida">
              <Foto url={f.url} alt={tr(f.espacio)} />
              <span className="etiqueta-espacio">{k === 0 ? tr('Portada · {0}', { 0: tr(f.espacio) }) : tr(f.espacio)}</span>
              <button type="button" className="quitar" aria-label={tr('Quitar foto')}
                onClick={() => cambiar({ fotos: d.fotos.filter((_, j) => j !== k) })}>
                <Icono nombre="cerrar" tamano={16} />
              </button>
            </div>
          ))}
        </div>
      )}
    </>
  );
}

// ---------------------------------------------------------------------------
// Paso 2 · Datos básicos (A05)
// ---------------------------------------------------------------------------
function PasoDatos({ d, cambiar, intentado }: PropsPaso & { intentado: boolean }) {
  const tituloMal = intentado && d.titulo.trim().length < 3;
  const precioMal = intentado && !(d.precio > 0);
  return (
    <>
      <div className="campo">
        <span className="etiqueta">{tr('Tipo de inmueble')}</span>
        <div className="chips">
          {Object.entries(TIPOS_INMUEBLE).map(([k, n]) => (
            <Chip key={k} activo={d.tipo === k} onClick={() => cambiar({ tipo: k as TipoInmueble })}>{tr(n)}</Chip>
          ))}
        </div>
      </div>
      <div className="campo">
        <label htmlFor="titulo">{tr('Título')}</label>
        <input id="titulo" className={`entrada${tituloMal ? ' invalida' : ''}`} maxLength={160}
          placeholder={tr('Ej. Habitación amoblada cerca a la U')} value={d.titulo} onChange={(e) => cambiar({ titulo: e.target.value })} />
        {tituloMal ? <span className="error-campo">{tr('Mínimo 3 caracteres')}</span> : <span className="ayuda">{d.titulo.length}/160</span>}
      </div>
      <div className="campo">
        <label htmlFor="precio">{tr('Precio mensual (COP)')}</label>
        <input id="precio" className={`entrada${precioMal ? ' invalida' : ''}`} inputMode="numeric" placeholder="850000"
          value={d.precio ? String(d.precio) : ''}
          onChange={(e) => cambiar({ precio: Number(e.target.value.replace(/\D/g, '')) || 0 })} />
        {precioMal ? <span className="error-campo">{tr('Escribe un precio mayor a 0')}</span> : d.precio > 0 && <span className="ayuda">{pesos(d.precio)} {tr('al mes')}</span>}
      </div>
      <div className="campo">
        <label htmlFor="descripcion">{tr('Descripción')}</label>
        <textarea id="descripcion" className="entrada" placeholder={tr('Cuenta cómo es el espacio, el ambiente y qué está cerca.')}
          value={d.descripcion} onChange={(e) => cambiar({ descripcion: e.target.value })} />
        <span className="ayuda">{tr('¿No sabes qué escribir? En el último paso la IA te lo redacta.')}</span>
      </div>
    </>
  );
}

// ---------------------------------------------------------------------------
// Paso 3 · Ubicación (A06)
// ---------------------------------------------------------------------------
function PasoUbicacion({ d, cambiar, intentado }: PropsPaso & { intentado: boolean }) {
  return (
    <>
      <div>
        <h2 style={{ fontSize: 20, fontWeight: 800 }}>{tr('¿Dónde queda?')}</h2>
        <p className="texto-suave" style={{ margin: '4px 0 0' }}>
          {tr('Los estudiantes buscan por barrio. Marca la ubicación en el mapa para que vean el punto exacto.')}</p>
      </div>
      <div className="dos-columnas">
        <div className="campo">
          <label htmlFor="barrio">{tr('Barrio')}</label>
          <input id="barrio" className={`entrada${intentado && d.barrio.trim().length < 2 ? ' invalida' : ''}`}
            placeholder={tr('Ej. Chapinero')} value={d.barrio} onChange={(e) => cambiar({ barrio: e.target.value })} />
        </div>
        <div className="campo">
          <label htmlFor="direccion">{tr('Dirección')}</label>
          <input id="direccion" className={`entrada${intentado && d.direccion.trim().length < 3 ? ' invalida' : ''}`}
            placeholder={tr('Ej. Cra. 7 #45-12')} value={d.direccion} onChange={(e) => cambiar({ direccion: e.target.value })} />
        </div>
      </div>
      <MapaPicker
        latitud={d.latitud}
        longitud={d.longitud}
        onChange={(lat, lng) => cambiar({ latitud: lat, longitud: lng })}
      />
    </>
  );
}

// ---------------------------------------------------------------------------
// Paso 4 · Especificaciones (A07)
// ---------------------------------------------------------------------------
function PasoEspecificaciones({ d, cambiar }: PropsPaso) {
  const e = d.especificaciones;
  const poner = (c: Partial<Especificaciones>) => cambiar({ especificaciones: { ...e, ...c } });

  const contador = (texto: string, icono: NombreIcono, valor: number, campo: 'habitaciones' | 'banos') => (
    <div className="contador">
      <span style={{ color: 'var(--verde-500)', display: 'flex' }}><Icono nombre={icono} /></span>
      <span className="crece" style={{ fontWeight: 600 }}>{texto}</span>
      <button type="button" className="boton boton-icono" disabled={valor <= 0} aria-label={tr('Menos {0}', { 0: texto })}
        onClick={() => poner({ [campo]: valor - 1 })}><Icono nombre="menos" tamano={18} /></button>
      <strong>{valor}</strong>
      <button type="button" className="boton boton-icono" disabled={valor >= 20} aria-label={tr('Más {0}', { 0: texto })}
        onClick={() => poner({ [campo]: valor + 1 })}><Icono nombre="mas" tamano={18} /></button>
    </div>
  );

  const interruptores: [string, NombreIcono, keyof Especificaciones][] = [
    [tr('Cocina'), 'cocina', 'cocina'],
    [tr('Wifi'), 'wifi', 'wifi'],
    [tr('Parqueadero'), 'carro', 'estacionamiento'],
    [tr('Acepta mascotas'), 'mascota', 'mascotas'],
    [tr('Servicios incluidos'), 'rayo', 'serviciosIncluidos'],
  ];

  return (
    <div className="dos-columnas" style={{ gap: 32 }}>
      <div>
        <span className="etiqueta">{tr('Espacios')}</span>
        {contador(tr('Habitaciones'), 'cama', e.habitaciones, 'habitaciones')}
        {contador(tr('Baños'), 'bano', e.banos, 'banos')}
      </div>
      <div>
        <span className="etiqueta">{tr('Qué incluye')}</span>
        {interruptores.map(([texto, icono, campo]) => (
          <div key={campo} className="fila-interruptor">
            <Icono nombre={icono} />
            <span className="crece">{texto}</span>
            <Interruptor etiqueta={texto} activo={e[campo] as boolean} onCambio={(v) => poner({ [campo]: v })} />
          </div>
        ))}
      </div>
    </div>
  );
}

// ---------------------------------------------------------------------------
// Paso 5 · Requisitos (A08)
// ---------------------------------------------------------------------------
function PasoRequisitos({ d, cambiar }: PropsPaso) {
  const [texto, setTexto] = useState('');
  const agregar = (r: string) => {
    const limpio = r.trim();
    if (!limpio || d.requisitos.includes(limpio)) return;
    cambiar({ requisitos: [...d.requisitos, limpio] });
    setTexto('');
  };
  return (
    <>
      <div>
        <h2 style={{ fontSize: 20, fontWeight: 800 }}>{tr('¿Qué le pides al estudiante?')}</h2>
        <p className="texto-suave" style={{ margin: '4px 0 0' }}>{tr('Es opcional. El estudiante confirmará que los cumple al solicitar.')}</p>
      </div>
      <form className="fila" onSubmit={(e) => { e.preventDefault(); agregar(texto); }}>
        <input className="entrada crece" placeholder={tr('Escribe un requisito')} value={texto} onChange={(e) => setTexto(e.target.value)} />
        <button type="submit" className="boton boton-primario"><Icono nombre="mas" tamano={18} /> {tr('Agregar')}</button>
      </form>
      <div>
        <span className="etiqueta texto-suave">{tr('Sugerencias')}</span>
        <div className="chips" style={{ marginTop: 8 }}>
          {SUGERIDOS.filter((s) => !d.requisitos.includes(tr(s))).map((s) => (
            <Chip key={s} icono="mas" onClick={() => agregar(tr(s))}>{tr(s)}</Chip>
          ))}
        </div>
      </div>
      {d.requisitos.length > 0 && (
        <ul className="pila" style={{ listStyle: 'none', padding: 0, margin: 0, gap: 8 }}>
          {d.requisitos.map((r) => (
            <li key={r} className="aviso aviso-exito" style={{ alignItems: 'center', padding: '6px 6px 6px 14px' }}>
              <Icono nombre="exito" tamano={18} />
              <span className="crece" style={{ fontWeight: 600 }}>{r}</span>
              <button type="button" className="boton boton-texto boton-chico" aria-label={tr('Quitar {0}', { 0: r })}
                onClick={() => cambiar({ requisitos: d.requisitos.filter((x) => x !== r) })}>
                <Icono nombre="cerrar" tamano={16} />
              </button>
            </li>
          ))}
        </ul>
      )}
    </>
  );
}

// ---------------------------------------------------------------------------
// Paso 6 · Revisión (A09)
// ---------------------------------------------------------------------------
function PasoRevision({ d, cambiar }: PropsPaso) {
  const e = d.especificaciones;
  const incluye = [
    e.cocina && tr('Cocina'), e.wifi && tr('Wifi'), e.estacionamiento && tr('Parqueadero'),
    e.mascotas && tr('Mascotas'), e.serviciosIncluidos && tr('Servicios incluidos'),
  ].filter(Boolean).join(', ');
  return (
    <>
    <div className="dos-columnas" style={{ gap: 24, alignItems: 'start' }}>
      <div className="pila" style={{ gap: 12 }}>
        <div style={{ aspectRatio: '4 / 3', borderRadius: 16, overflow: 'hidden' }}>
          <Foto url={d.fotos[0]?.url} />
        </div>
        <div>
          <h2 style={{ fontSize: 20, fontWeight: 800 }}>{d.titulo || tr('Sin título')}</h2>
          <p className="texto-suave" style={{ margin: '4px 0 0' }}>{d.barrio} · {d.direccion}</p>
          <p style={{ margin: '12px 0 0', whiteSpace: 'pre-line' }}>{d.descripcion || tr('Sin descripción')}</p>
        </div>
      </div>
      <div className="pila" style={{ gap: 16 }}>
        <ListaDatos filas={[
          { etiqueta: tr('Tipo'), valor: tipoInmueble(d.tipo) },
          { etiqueta: tr('Fotos'), valor: d.fotos.length },
          { etiqueta: tr('Habitaciones / baños'), valor: `${e.habitaciones} / ${e.banos}` },
          { etiqueta: tr('Incluye'), valor: incluye || '—' },
          { etiqueta: tr('Requisitos'), valor: d.requisitos.length || tr('Ninguno') },
          { etiqueta: tr('Precio mensual'), valor: pesos(d.precio), resaltar: true },
        ]} />
        <Aviso tipo="exito">{tr('Al publicar, el inmueble quedará disponible y visible para los estudiantes.')}</Aviso>
      </div>
    </div>
    <AsistenteDescripcion d={d} cambiar={cambiar} />
    </>
  );
}

/** Opción B de IA: redacta título y descripción con los datos ya llenados. El arrendador decide si la usa. */
function AsistenteDescripcion({ d, cambiar }: PropsPaso) {
  const { ia } = useDependencias();
  const avisos = useAvisos();
  const [notas, setNotas] = useState('');
  const [sugerencia, setSugerencia] = useState<DescripcionIA | null>(null);

  const generar = async () => {
    try {
      setSugerencia(await ia.redactarDescripcion(d, notas));
    } catch (e) {
      avisos.error(e);
    }
  };
  const usar = () => {
    if (!sugerencia) return;
    cambiar({ titulo: sugerencia.titulo, descripcion: sugerencia.descripcion });
    setSugerencia(null);
    avisos.ok(tr('Listo, se usó la sugerencia. Puedes editarla en «Datos básicos».'));
  };

  return (
    <div className="tarjeta-ia pila" style={{ gap: 12 }}>
      <div className="fila" style={{ gap: 8 }}>
        <Icono nombre="destello" tamano={18} />
        <strong>{tr('Mejora tu anuncio con IA')}</strong>
        <span className="etiqueta-ia">{tr('IA')}</span>
      </div>
      <p className="texto-suave texto-chico" style={{ margin: 0 }}>
        {tr('Escribe lo que quieras destacar y la IA redacta el título y la descripción con los datos que ya llenaste. Tú decides si la usas.')}</p>
      <textarea className="entrada" rows={2} maxLength={1000} value={notas} onChange={(e) => setNotas(e.target.value)}
        aria-label={tr('Qué quieres destacar')} placeholder={tr('Ej. queda a 5 minutos de la Javeriana y tiene muy buena luz')} />
      <div>
        <BotonAccion variante="secundario" accion={generar}>
          <Icono nombre="destello" tamano={18} /> {sugerencia ? tr('Generar otra versión') : tr('Generar título y descripción')}
        </BotonAccion>
      </div>
      {sugerencia && (
        <div className="sugerencia-ia pila" style={{ gap: 8 }}>
          <strong>{sugerencia.titulo}</strong>
          <p style={{ margin: 0, whiteSpace: 'pre-line' }}>{sugerencia.descripcion}</p>
          <span className="texto-chico texto-suave">
            {tr('Generado')}{' '}{sugerencia.fuente === 'gemini' ? tr('con Gemini') : tr('con plantillas locales (sin clave de Gemini)')}
          </span>
          <div className="fila">
            <button type="button" className="boton boton-primario boton-chico" onClick={usar}>{tr('Usar esta versión')}</button>
            <button type="button" className="boton boton-texto boton-chico" onClick={() => setSugerencia(null)}>{tr('Descartar')}</button>
          </div>
        </div>
      )}
    </div>
  );
}
