import { Link } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useUsuario } from '../../aplicacion/sesion';
import { useCarga } from '../../aplicacion/useCarga';
import { fecha, pesos } from '../../nucleo/formato';
import { EtiquetaEstado, VistaCarga } from '../componentes/comunes';
import { Icono, type NombreIcono } from '../componentes/Icono';
import { Tabla } from './comunesAdmin';

import { tr } from '../../nucleo/i18n';
/** AD01 · Resumen del administrador: cifras de todo el sistema y la actividad más reciente. */
export function ResumenAdmin() {
  const u = useUsuario();
  const { admin } = useDependencias();
  const carga = useCarga(async () => {
    const [e, solicitudes, pagos] = await Promise.all([admin.estadisticas(), admin.solicitudes(), admin.pagos()]);
    return { e, solicitudes: solicitudes.elementos.slice(0, 5), pagos: pagos.elementos.slice(0, 5) };
  }, [admin]);

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Hola,')}{' '}{u.nombre.split(' ')[0]}</h1>
          <p className="subtitulo-pagina">{tr('Así va UniArrienda')}</p>
        </div>
        <button className="boton boton-secundario" onClick={() => void carga.recargar()}>
          <Icono nombre="refrescar" tamano={18} /> {tr('Actualizar')}</button>
      </div>

      <VistaCarga carga={carga}>
        {({ e, solicitudes, pagos }) => {
          const cifras: [string, string | number, NombreIcono, string, string, string?, string?][] = [
            [tr('Usuarios'), e.usuarios, 'persona', 'var(--verde-50)', 'var(--verde-700)',
              tr('{0} admin', { 0: e.administradores }), '/admin/usuarios'],
            [tr('Estudiantes'), e.estudiantes, 'universidad', 'var(--azul-50)', 'var(--azul-700)', undefined,
              '/admin/usuarios?rol=estudiante'],
            [tr('Arrendadores'), e.arrendadores, 'llave', 'var(--azul-50)', 'var(--azul-700)', undefined,
              '/admin/usuarios?rol=arrendador'],
            [tr('Inmuebles'), e.inmuebles, 'edificio', 'var(--verde-50)', 'var(--verde-700)',
              tr('{0} disponibles', { 0: e.inmueblesDisponibles }), '/admin/inmuebles'],
            [tr('Suspendidos'), e.inmueblesSuspendidos, 'prohibido', 'var(--rojo-50)', 'var(--rojo-700)', undefined,
              '/admin/inmuebles?estado=suspendido'],
            [tr('Solicitudes'), e.solicitudes, 'documento', 'var(--n100)', 'var(--n900)',
              tr('{0} pendientes', { 0: e.solicitudesPendientes }), '/admin/actividad?ver=solicitudes'],
            [tr('Pendientes'), e.solicitudesPendientes, 'reloj', 'var(--amarillo-50)', 'var(--ambar-700)', undefined,
              '/admin/actividad?ver=solicitudes&estado=pendiente'],
            [tr('Reservas'), e.reservas, 'calendario', 'var(--n100)', 'var(--n900)',
              tr('{0} confirmadas', { 0: e.reservasConfirmadas }), '/admin/actividad?ver=reservas'],
            [tr('Pagos aprobados'), e.pagosAprobados, 'tarjeta', 'var(--verde-50)', 'var(--verde-700)', undefined,
              '/admin/actividad?ver=pagos&estado=aprobado'],
            [tr('Ingresos'), pesos(e.ingresos), 'recibo', 'var(--amarillo-50)', 'var(--ambar-700)', tr('pagos aprobados'),
              '/admin/actividad?ver=pagos&estado=aprobado'],
          ];
          return (
            <div className="pila" style={{ gap: 32 }}>
              <div className="estadisticas admin">
                {cifras.map(([texto, n, icono, fondo, color, nota, enlace]) => (
                  <Link key={texto} to={enlace ?? '#'} className="estadistica" style={{ background: fondo, color }}>
                    <Icono nombre={icono} tamano={22} />
                    <strong style={typeof n === 'string' ? { fontSize: 22 } : undefined}>{n}</strong>
                    <span>{texto}</span>
                    {nota && <small>{nota}</small>}
                  </Link>
                ))}
              </div>

              <section>
                <div className="fila-espacio" style={{ marginBottom: 12 }}>
                  <h2 className="titulo-seccion" style={{ margin: 0 }}>{tr('Solicitudes recientes')}</h2>
                  <Link to="/admin/actividad?ver=solicitudes" className="boton boton-texto">
                    {tr('Ver todas')}{' '}<Icono nombre="derecha" tamano={16} />
                  </Link>
                </div>
                <Tabla columnas={[tr('Estudiante'), tr('Inmueble'), tr('Arrendador'), tr('Fecha'), tr('Estado')]}
                  hayFilas={solicitudes.length > 0} vacio={tr('Aún no hay solicitudes.')}>
                  {solicitudes.map((s) => (
                    <tr key={s.id}>
                      <td><strong>{s.estudianteNombre}</strong></td>
                      <td><Link to={`/inmuebles/${s.inmuebleId}`}>{s.inmuebleTitulo}</Link></td>
                      <td>{s.arrendadorNombre}</td>
                      <td>{fecha(s.fecha)}</td>
                      <td><EtiquetaEstado estado={s.estado} /></td>
                    </tr>
                  ))}
                </Tabla>
              </section>

              <section>
                <div className="fila-espacio" style={{ marginBottom: 12 }}>
                  <h2 className="titulo-seccion" style={{ margin: 0 }}>{tr('Pagos recientes')}</h2>
                  <Link to="/admin/actividad?ver=pagos" className="boton boton-texto">
                    {tr('Ver todos')}{' '}<Icono nombre="derecha" tamano={16} />
                  </Link>
                </div>
                <Tabla columnas={[tr('Inmueble'), tr('Estudiante'), tr('Arrendador'), { texto: tr('Monto'), clase: 'num' }, tr('Estado')]}
                  hayFilas={pagos.length > 0} vacio={tr('Aún no hay pagos.')}>
                  {pagos.map((p) => (
                    <tr key={p.id}>
                      <td>{p.inmuebleTitulo}</td>
                      <td>{p.estudianteNombre}</td>
                      <td>{p.arrendadorNombre}</td>
                      <td className="num"><strong>{pesos(p.monto)}</strong></td>
                      <td><EtiquetaEstado estado={p.estado} /></td>
                    </tr>
                  ))}
                </Tabla>
              </section>
            </div>
          );
        }}
      </VistaCarga>
    </>
  );
}
