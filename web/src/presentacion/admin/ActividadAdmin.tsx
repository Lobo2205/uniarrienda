import { Link, useSearchParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { usePaginado } from '../../aplicacion/usePaginado';
import { fecha, pesos } from '../../nucleo/formato';
import { Chip, EtiquetaEstado, nombreEstado, VerMas, VistaCarga } from '../componentes/comunes';
import { Tabla } from './comunesAdmin';

import { tr } from '../../nucleo/i18n';
type Vista = 'solicitudes' | 'reservas' | 'pagos';

const VISTAS: { id: Vista; texto: string; estados: string[] }[] = [
  { id: 'solicitudes', texto: 'Solicitudes', estados: ['pendiente', 'aprobada', 'rechazada', 'cancelada'] },
  { id: 'reservas', texto: 'Reservas', estados: ['activa', 'confirmada', 'cancelada'] },
  { id: 'pagos', texto: 'Pagos', estados: ['sin_iniciar', 'pendiente', 'confirmando', 'aprobado', 'rechazado'] },
];

/** AD04 · Actividad: solicitudes, reservas y pagos de toda la plataforma (solo lectura). */
export function ActividadAdmin() {
  const [params, setParams] = useSearchParams();
  const vista = (VISTAS.find((v) => v.id === params.get('ver'))?.id ?? 'solicitudes') as Vista;
  const estado = params.get('estado');
  const config = VISTAS.find((v) => v.id === vista)!;

  const ir = (v: Vista, e: string | null = null) => {
    const p = new URLSearchParams({ ver: v });
    if (e) p.set('estado', e);
    setParams(p, { replace: true });
  };

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Actividad')}</h1>
          <p className="subtitulo-pagina">{tr('Todo lo que pasa entre estudiantes y arrendadores')}</p>
        </div>
      </div>

      <div className="pestanas" role="tablist">
        {VISTAS.map((v) => (
          <button key={v.id} role="tab" aria-selected={vista === v.id}
            className={`boton ${vista === v.id ? 'boton-primario' : 'boton-secundario'} boton-chico`}
            onClick={() => ir(v.id)}>
            {tr(v.texto)}
          </button>
        ))}
      </div>

      <div className="chips" style={{ marginBottom: 16 }}>
        <Chip activo={!estado} onClick={() => ir(vista)}>{tr('Todos')}</Chip>
        {config.estados.map((e) => (
          <Chip key={e} activo={estado === e} onClick={() => ir(vista, e)}>{nombreEstado(e)}</Chip>
        ))}
      </div>

      {vista === 'solicitudes' && <Solicitudes estado={estado} />}
      {vista === 'reservas' && <Reservas estado={estado} />}
      {vista === 'pagos' && <Pagos estado={estado} />}
    </>
  );
}

function Solicitudes({ estado }: { estado: string | null }) {
  const { admin } = useDependencias();
  const carga = usePaginado((desde) => admin.solicitudes(estado, desde), [admin, estado]);
  return (
    <VistaCarga carga={carga}>
      {({ elementos: lista }) => (
        <>
        <Tabla hayFilas={lista.length > 0} vacio={tr('No hay solicitudes con ese estado.')}
          columnas={['#', tr('Estudiante'), tr('Inmueble'), tr('Arrendador'), tr('Fecha'), tr('Estado')]}>
          {lista.map((s) => (
            <tr key={s.id}>
              <td className="texto-suave">{s.id}</td>
              <td><strong>{s.estudianteNombre}</strong></td>
              <td><Link to={`/inmuebles/${s.inmuebleId}`}>{s.inmuebleTitulo}</Link></td>
              <td>{s.arrendadorNombre}</td>
              <td>{fecha(s.fecha)}</td>
              <td><EtiquetaEstado estado={s.estado} /></td>
            </tr>
          ))}
        </Tabla>
        <VerMas paginado={carga} />
        </>
      )}
    </VistaCarga>
  );
}

function Reservas({ estado }: { estado: string | null }) {
  const { admin } = useDependencias();
  const carga = usePaginado((desde) => admin.reservas(estado, desde), [admin, estado]);
  return (
    <VistaCarga carga={carga}>
      {({ elementos: lista }) => (
        <>
        <Tabla hayFilas={lista.length > 0} vacio={tr('No hay reservas con ese estado.')}
          columnas={['#', tr('Inmueble'), tr('Estudiante'), tr('Arrendador'), tr('Inicio'), { texto: tr('Monto'), clase: 'num' }, tr('Reserva'), tr('Pago')]}>
          {lista.map((r) => (
            <tr key={r.id}>
              <td className="texto-suave">{r.id}</td>
              <td>{r.inmuebleTitulo}</td>
              <td>{r.estudianteNombre}</td>
              <td>{r.arrendadorNombre}</td>
              <td>{fecha(r.fechaInicio)}</td>
              <td className="num"><strong>{pesos(r.monto)}</strong></td>
              <td><EtiquetaEstado estado={r.estado} /></td>
              <td>{r.pagoEstado ? <EtiquetaEstado estado={r.pagoEstado} /> : '—'}</td>
            </tr>
          ))}
        </Tabla>
        <VerMas paginado={carga} />
        </>
      )}
    </VistaCarga>
  );
}

function Pagos({ estado }: { estado: string | null }) {
  const { admin } = useDependencias();
  const carga = usePaginado((desde) => admin.pagos(estado, desde), [admin, estado]);
  return (
    <VistaCarga carga={carga}>
      {({ elementos: lista, total: cuantos }) => {
        const total = lista.filter((p) => p.estado === 'aprobado').reduce((a, p) => a + p.monto, 0);
        return (
          <div className="pila" style={{ gap: 12 }}>
            {lista.length > 0 && (
              <span className="texto-suave">
                {cuantos} {tr('pago(s) · aprobados en lo cargado:')}{' '}<strong style={{ color: 'var(--verde-700)' }}>{pesos(total)}</strong>
              </span>
            )}
            <Tabla hayFilas={lista.length > 0} vacio={tr('No hay pagos con ese estado.')}
              columnas={['#', tr('Inmueble'), tr('Estudiante'), tr('Arrendador'), tr('Pasarela'), tr('Fecha de pago'),
                { texto: tr('Monto'), clase: 'num' }, tr('Estado')]}>
              {lista.map((p) => (
                <tr key={p.id}>
                  <td className="texto-suave">{p.id}</td>
                  <td>{p.inmuebleTitulo}</td>
                  <td>{p.estudianteNombre}</td>
                  <td>{p.arrendadorNombre}</td>
                  <td className="texto-chico" title={p.referencia ?? undefined}>{p.pasarela}</td>
                  <td>{p.fechaPago ? fecha(p.fechaPago) : '—'}</td>
                  <td className="num"><strong>{pesos(p.monto)}</strong></td>
                  <td><EtiquetaEstado estado={p.estado} /></td>
                </tr>
              ))}
            </Tabla>
            <VerMas paginado={carga} />
          </div>
        );
      }}
    </VistaCarga>
  );
}
