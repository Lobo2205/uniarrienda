import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { usePaginado } from '../../aplicacion/usePaginado';
import { filtrosActivos, filtrosAQuery, type BusquedaIA, type Filtros, type TipoInmueble } from '../../dominio/modelos';
import { pesos, TIPOS_INMUEBLE, tipoInmueble } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { Aviso, Chip, EstadoVacio, Interruptor, TarjetaInmueble, VerMas, VistaCarga } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** Los filtros viven en la URL (?tipo=casa&wifi=true): se pueden compartir y el botón Atrás funciona. */
function leerFiltros(p: URLSearchParams): Filtros {
  const num = (k: string) => (p.get(k) && !Number.isNaN(Number(p.get(k))) ? Number(p.get(k)) : null);
  const tipo = p.get('tipo');
  return {
    texto: p.get('texto') ?? '',
    tipo: tipo && tipo in TIPOS_INMUEBLE ? (tipo as TipoInmueble) : null,
    precioMin: num('precio_min'),
    precioMax: num('precio_max'),
    barrio: p.get('barrio') ?? '',
    wifi: p.get('wifi') === 'true',
    mascotas: p.get('mascotas') === 'true',
  };
}

/** E02–E03 · Búsqueda con texto y filtros. */
export function Buscar() {
  const { inmuebles } = useDependencias();
  const [params, setParams] = useSearchParams();
  const filtros = useMemo(() => leerFiltros(params), [params]);
  const [texto, setTexto] = useState(filtros.texto);
  const [abierto, setAbierto] = useState(false);
  const clave = params.toString();

  const carga = usePaginado((desde) => inmuebles.buscar(filtros, desde), [clave, inmuebles]);

  const aplicar = (cambios: Partial<Filtros>) =>
    setParams(filtrosAQuery({ ...filtros, ...cambios }), { replace: true });

  // Antirrebote: espera 400 ms después de la última tecla antes de buscar.
  useEffect(() => {
    if (texto === filtros.texto) return;
    const t = setTimeout(() => aplicar({ texto }), 400);
    return () => clearTimeout(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [texto]);

  const activos = filtrosActivos(filtros);
  const quitables: [string, Partial<Filtros>][] = [];
  if (filtros.tipo) quitables.push([tipoInmueble(filtros.tipo), { tipo: null }]);
  if (filtros.precioMin !== null) quitables.push([tr('Desde {0}', { 0: pesos(filtros.precioMin) }), { precioMin: null }]);
  if (filtros.precioMax !== null) quitables.push([tr('Hasta {0}', { 0: pesos(filtros.precioMax) }), { precioMax: null }]);
  if (filtros.barrio) quitables.push([filtros.barrio, { barrio: '' }]);
  if (filtros.wifi) quitables.push([tr('Wifi'), { wifi: false }]);
  if (filtros.mascotas) quitables.push([tr('Mascotas'), { mascotas: false }]);

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Buscar vivienda')}</h1>
          <p className="subtitulo-pagina">{tr('Filtra por tipo, precio, barrio y servicios')}</p>
        </div>
      </div>

      <BuscadorIA alEntender={(f) => { setTexto(f.texto); setParams(filtrosAQuery(f), { replace: true }); }} />

      <div className="fila" style={{ marginBottom: 16 }}>
        <div className="entrada-icono crece">
          <Icono nombre="buscar" tamano={18} />
          <input className="entrada" placeholder={tr('Barrio, título o descripción')} value={texto}
            aria-label={tr('Buscar')} onChange={(e) => setTexto(e.target.value)} />
        </div>
        <button className="boton boton-secundario boton-filtros-movil" onClick={() => setAbierto(!abierto)}>
          <Icono nombre="filtros" tamano={18} /> {tr('Filtros')}{activos > 0 && ` (${activos})`}
        </button>
      </div>

      <div className="busqueda">
        <PanelFiltros filtros={filtros} abierto={abierto} alAplicar={aplicar}
          alLimpiar={() => { setTexto(''); setParams({}, { replace: true }); }} />

        <div>
          {quitables.length > 0 && (
            <div className="chips" style={{ marginBottom: 16 }}>
              {quitables.map(([t, c]) => (
                <button key={t} className="chip chip-quitar" onClick={() => aplicar(c)}>
                  {t} <Icono nombre="cerrar" tamano={14} />
                </button>
              ))}
            </div>
          )}
          <VistaCarga carga={carga}>
            {({ elementos: lista, total }) =>
              lista.length === 0 ? (
                <EstadoVacio icono="buscar" titulo={tr('Sin resultados')} mensaje={tr('Prueba con otro barrio o quita algunos filtros.')}
                  accion={<button className="boton boton-secundario" onClick={() => { setTexto(''); setParams({}, { replace: true }); }}>{tr('Limpiar filtros')}</button>} />
              ) : (
                <>
                  <p className="texto-suave texto-chico" style={{ margin: '0 0 12px', fontWeight: 600 }}>
                    {total === 1 ? tr('1 resultado') : tr('{0} resultados', { 0: total })}
                  </p>
                  <div className="rejilla-inmuebles">
                    {lista.map((i) => <TarjetaInmueble key={i.id} inmueble={i} />)}
                  </div>
                  <VerMas paginado={carga} />
                </>
              )
            }
          </VistaCarga>
        </div>
      </div>
    </>
  );
}

/** Opción A de IA: la persona escribe lo que busca como lo diría y el backend lo convierte en filtros. */
function BuscadorIA({ alEntender }: { alEntender: (f: Filtros) => void }) {
  const { ia } = useDependencias();
  const avisos = useAvisos();
  const [frase, setFrase] = useState('');
  const [resultado, setResultado] = useState<BusquedaIA | null>(null);
  const [ocupado, setOcupado] = useState(false);

  const enviar = async (e: FormEvent) => {
    e.preventDefault();
    if (frase.trim().length < 3 || ocupado) return;
    setOcupado(true);
    try {
      const r = await ia.interpretarBusqueda(frase);
      setResultado(r);
      if (r.entendido) alEntender(r.filtros);
    } catch (error) {
      avisos.error(error);
    } finally {
      setOcupado(false);
    }
  };

  return (
    <form className="tarjeta tarjeta-ia" onSubmit={enviar} style={{ marginBottom: 16 }}>
      <div className="fila" style={{ gap: 8 }}>
        <Icono nombre="destello" tamano={18} />
        <strong>{tr('Busca con tus palabras')}</strong>
        <span className="etiqueta-ia">{tr('IA')}</span>
      </div>
      <div className="fila">
        <input className="entrada crece" maxLength={300} value={frase} onChange={(e) => setFrase(e.target.value)}
          aria-label={tr('Describe lo que buscas')}
          placeholder={tr('Ej. habitación en Chapinero con wifi por menos de 900 mil')} />
        <button className="boton boton-primario" type="submit" disabled={ocupado || frase.trim().length < 3}>
          {ocupado ? tr('Pensando…') : tr('Buscar con IA')}
        </button>
      </div>
      {resultado && (resultado.entendido ? (
        <p className="texto-chico texto-suave" style={{ margin: 0 }}>
          {tr('Apliqué los filtros que entendí (')}{resultado.fuente === 'gemini' ? tr('con Gemini') : tr('con el intérprete local')}{tr('). Puedes quitarlos o ajustarlos abajo.')}</p>
      ) : (
        <Aviso tipo="info">
          {tr('No encontré tipo, barrio, precio ni servicios en tu frase. Prueba, por ejemplo: «apartaestudio en Teusaquillo hasta 1,2 millones».')}</Aviso>
      ))}
    </form>
  );
}

function PanelFiltros({
  filtros, abierto, alAplicar, alLimpiar,
}: { filtros: Filtros; abierto: boolean; alAplicar: (c: Partial<Filtros>) => void; alLimpiar: () => void }) {
  // Precio y barrio se escriben localmente y se aplican al salir del campo o con Enter.
  const [min, setMin] = useState(filtros.precioMin?.toString() ?? '');
  const [max, setMax] = useState(filtros.precioMax?.toString() ?? '');
  const [barrio, setBarrio] = useState(filtros.barrio);

  useEffect(() => {
    setMin(filtros.precioMin?.toString() ?? '');
    setMax(filtros.precioMax?.toString() ?? '');
    setBarrio(filtros.barrio);
  }, [filtros.precioMin, filtros.precioMax, filtros.barrio]);

  const aplicarTexto = () =>
    alAplicar({
      precioMin: min ? Number(min) : null,
      precioMax: max ? Number(max) : null,
      barrio: barrio.trim(),
    });
  const soloNumeros = (v: string) => v.replace(/\D/g, '');

  return (
    <aside className={`filtros tarjeta${abierto ? ' abierto' : ''}`} style={{ paddingTop: 8, paddingBottom: 8 }}>
      <div className="grupo">
        <div className="fila-espacio">
          <strong>{tr('Filtros')}</strong>
          <button className="boton boton-texto boton-chico" onClick={alLimpiar}>{tr('Limpiar')}</button>
        </div>
      </div>
      <div className="grupo">
        <span className="etiqueta">{tr('Tipo de inmueble')}</span>
        <div className="chips">
          {Object.entries(TIPOS_INMUEBLE).map(([clave, nombre]) => (
            <Chip key={clave} activo={filtros.tipo === clave}
              onClick={() => alAplicar({ tipo: filtros.tipo === clave ? null : (clave as TipoInmueble) })}>
              {tr(nombre)}
            </Chip>
          ))}
        </div>
      </div>
      <div className="grupo">
        <span className="etiqueta">{tr('Precio mensual (COP)')}</span>
        <div className="fila">
          <input className="entrada" inputMode="numeric" placeholder={tr('Mínimo')} aria-label={tr('Precio mínimo')} value={min}
            onChange={(e) => setMin(soloNumeros(e.target.value))} onBlur={aplicarTexto}
            onKeyDown={(e) => e.key === 'Enter' && aplicarTexto()} />
          <input className="entrada" inputMode="numeric" placeholder={tr('Máximo')} aria-label={tr('Precio máximo')} value={max}
            onChange={(e) => setMax(soloNumeros(e.target.value))} onBlur={aplicarTexto}
            onKeyDown={(e) => e.key === 'Enter' && aplicarTexto()} />
        </div>
      </div>
      <div className="grupo">
        <span className="etiqueta">{tr('Barrio')}</span>
        <input className="entrada" placeholder={tr('Ej. Chapinero')} value={barrio} onChange={(e) => setBarrio(e.target.value)}
          onBlur={aplicarTexto} onKeyDown={(e) => e.key === 'Enter' && aplicarTexto()} />
      </div>
      <div className="grupo">
        <div className="fila" style={{ justifyContent: 'space-between' }}>
          <span className="fila" style={{ gap: 8 }}><Icono nombre="wifi" tamano={18} /> {tr('Con wifi')}</span>
          <Interruptor etiqueta={tr('Con wifi')} activo={filtros.wifi} onCambio={(v) => alAplicar({ wifi: v })} />
        </div>
        <div className="fila" style={{ justifyContent: 'space-between' }}>
          <span className="fila" style={{ gap: 8 }}><Icono nombre="mascota" tamano={18} /> {tr('Acepta mascotas')}</span>
          <Interruptor etiqueta={tr('Acepta mascotas')} activo={filtros.mascotas} onCambio={(v) => alAplicar({ mascotas: v })} />
        </div>
      </div>
    </aside>
  );
}
