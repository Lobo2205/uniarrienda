import { Link } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useUsuario } from '../../aplicacion/sesion';
import { useCarga } from '../../aplicacion/useCarga';
import { fecha } from '../../nucleo/formato';
import { Aviso, EtiquetaEstado, ItemLista, TarjetaInmueble, VistaCarga } from '../componentes/comunes';
import { Icono, type NombreIcono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** A01 · Panel del arrendador: cifras, solicitudes por revisar e inmuebles. */
export function Panel() {
  const u = useUsuario();
  const { inmuebles, solicitudes } = useDependencias();
  const carga = useCarga(async () => {
    const [mios, recibidas] = await Promise.all([inmuebles.mios(), solicitudes.recibidas()]);
    return { mios, recibidas };
  }, [inmuebles, solicitudes]);

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Hola,')}{' '}{u.nombre.split(' ')[0]}</h1>
          <p className="subtitulo-pagina">{tr('Así van tus arriendos')}</p>
        </div>
        <Link to="/publicar" className="boton boton-primario">
          <Icono nombre="mas" tamano={18} /> {tr('Publicar inmueble')}</Link>
      </div>
      <VistaCarga carga={carga}>
        {({ mios, recibidas }) => {
          const pendientes = recibidas.filter((s) => s.estado === 'pendiente');
          const datos: [string, number, NombreIcono, string, string][] = [
            [tr('Inmuebles'), mios.length, 'edificio', 'var(--verde-50)', 'var(--verde-700)'],
            [tr('Disponibles'), mios.filter((i) => i.disponible).length, 'exito', 'var(--azul-50)', 'var(--azul-700)'],
            [tr('Pendientes'), pendientes.length, 'reloj', 'var(--amarillo-50)', 'var(--ambar-700)'],
            [tr('Aprobadas'), recibidas.filter((s) => s.estado === 'aprobada').length, 'check', 'var(--verde-50)', 'var(--verde-700)'],
          ];
          return (
            <div className="pila" style={{ gap: 32 }}>
              <div className="estadisticas">
                {datos.map(([texto, n, icono, fondo, color]) => (
                  <div key={texto} className="estadistica" style={{ background: fondo, color }}>
                    <Icono nombre={icono} tamano={22} />
                    <strong>{n}</strong>
                    <span>{texto}</span>
                  </div>
                ))}
              </div>

              <section>
                <div className="fila-espacio" style={{ marginBottom: 12 }}>
                  <h2 className="titulo-seccion" style={{ margin: 0 }}>{tr('Solicitudes por revisar')}</h2>
                  <Link to="/solicitudes" className="boton boton-texto">{tr('Ver todas')}{' '}<Icono nombre="derecha" tamano={16} /></Link>
                </div>
                {pendientes.length === 0 ? (
                  <Aviso>{tr('No tienes solicitudes pendientes por ahora.')}</Aviso>
                ) : (
                  <div className="pila" style={{ gap: 12 }}>
                    {pendientes.slice(0, 5).map((s) => (
                      <ItemLista key={s.id} enlace={`/solicitudes/${s.id}`} foto={s.inmuebleFoto}
                        titulo={s.estudianteNombre ?? tr('Estudiante #{0}', { 0: s.estudianteId })}
                        subtitulo={`${s.inmuebleTitulo ?? ''} · ${fecha(s.fecha)}`}
                        derecha={<EtiquetaEstado estado="pendiente" />} />
                    ))}
                  </div>
                )}
              </section>

              <section>
                <div className="fila-espacio" style={{ marginBottom: 12 }}>
                  <h2 className="titulo-seccion" style={{ margin: 0 }}>{tr('Tus inmuebles')}</h2>
                  <Link to="/mis-inmuebles" className="boton boton-texto">{tr('Administrar')}{' '}<Icono nombre="derecha" tamano={16} /></Link>
                </div>
                {mios.length === 0 ? (
                  <Aviso tipo="alerta">{tr('Aún no publicas inmuebles. Empieza con el botón “Publicar inmueble”.')}</Aviso>
                ) : (
                  <div className="rejilla-inmuebles">
                    {mios.slice(0, 4).map((i) => <TarjetaInmueble key={i.id} inmueble={i} />)}
                  </div>
                )}
              </section>
            </div>
          );
        }}
      </VistaCarga>
    </>
  );
}
