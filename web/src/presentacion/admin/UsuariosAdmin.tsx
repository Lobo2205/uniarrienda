import { useState, type FormEvent } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useUsuario } from '../../aplicacion/sesion';
import { usePaginado } from '../../aplicacion/usePaginado';
import { type NuevoAdministrador, type Rol, type UsuarioAdmin } from '../../dominio/modelos';
import { iniciales } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { BotonAccion, Chip, EtiquetaEstado, VerMas, VistaCarga } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';
import { Buscador, Tabla, useDemora } from './comunesAdmin';

import { tr } from '../../nucleo/i18n';
const ROLES: [Rol | null, string][] = [
  [null, 'Todos'], ['estudiante', 'Estudiantes'], ['arrendador', 'Arrendadores'], ['administrador', 'Administradores'],
];

/** AD02 · Usuarios: buscar, filtrar por rol, eliminar y crear administradores. */
export function UsuariosAdmin() {
  const yo = useUsuario();
  const { admin } = useDependencias();
  const avisos = useAvisos();
  const [params, setParams] = useSearchParams();
  const rol = (params.get('rol') as Rol | null) ?? null;
  const [texto, setTexto] = useState(params.get('texto') ?? '');
  const busqueda = useDemora(texto);
  const [creando, setCreando] = useState(false);

  const carga = usePaginado((desde) => admin.usuarios({ rol, texto: busqueda }, desde), [admin, rol, busqueda]);

  const elegirRol = (r: Rol | null) => {
    const p = new URLSearchParams(params);
    if (r) p.set('rol', r); else p.delete('rol');
    setParams(p, { replace: true });
  };

  const eliminar = async (u: UsuarioAdmin) => {
    const extra = u.rol === 'arrendador' && u.inmuebles
      ? tr(' También se borrarán sus {0} inmueble(s) y las solicitudes que recibieron.', { 0: u.inmuebles })
      : u.rol === 'estudiante' && u.solicitudes ? tr(' También se borrarán sus {0} solicitud(es).', { 0: u.solicitudes }) : '';
    const si = await avisos.confirmar({
      titulo: tr('Eliminar usuario'),
      mensaje: tr('Se eliminará la cuenta de {0} ({1}).{2} Esta acción no se puede deshacer.', { 0: u.nombre, 1: u.correo, 2: extra }),
      si: tr('Eliminar'),
      peligro: true,
    });
    if (!si) return;
    try {
      await admin.eliminarUsuario(u.id);
      avisos.ok(tr('Usuario eliminado'));
      await carga.recargar();
    } catch (e) {
      avisos.error(e);
    }
  };

  return (
    <>
      <div className="cabecera-pagina">
        <div>
          <h1 className="titulo-pagina">{tr('Usuarios')}</h1>
          <p className="subtitulo-pagina">{tr('Estudiantes, arrendadores y administradores registrados')}</p>
        </div>
        <button className="boton boton-primario" onClick={() => setCreando(true)}>
          <Icono nombre="mas" tamano={18} /> {tr('Nuevo administrador')}</button>
      </div>

      <div className="barra-admin">
        <Buscador valor={texto} onCambio={setTexto} placeholder={tr('Buscar por nombre o correo')} />
        <div className="chips">
          {ROLES.map(([r, nombre]) => (
            <Chip key={nombre} activo={rol === r} onClick={() => elegirRol(r)}>{tr(nombre)}</Chip>
          ))}
        </div>
      </div>

      <VistaCarga carga={carga}>
        {({ elementos: lista }) => (
          <>
          <Tabla hayFilas={lista.length > 0} vacio={tr('No hay usuarios con esos filtros.')}
            columnas={[tr('Usuario'), tr('Teléfono'), tr('Rol'), tr('Actividad'), { texto: tr('Acciones'), clase: 'acciones' }]}>
            {lista.map((u) => (
              <tr key={u.id}>
                <td>
                  <div className="celda-persona">
                    <span className="avatar avatar-chico">{iniciales(u.nombre)}</span>
                    <div style={{ minWidth: 0 }}>
                      <strong className="recortar" style={{ display: 'block' }}>
                        {u.nombre}{u.id === yo.id && <span className="texto-suave"> {tr('(tú)')}</span>}
                      </strong>
                      <span className="texto-chico texto-suave">{u.correo}</span>
                    </div>
                  </div>
                </td>
                <td>{u.telefono}</td>
                <td><EtiquetaEstado estado={u.rol} /></td>
                <td className="texto-chico texto-suave">
                  {u.rol === 'arrendador' && tr('{0} inmueble(s)', { 0: u.inmuebles })}
                  {u.rol === 'estudiante' && tr('{0} solicitud(es) · {1}', { 0: u.solicitudes, 1: u.universidad ?? '' })}
                  {u.rol === 'administrador' && '—'}
                </td>
                <td className="acciones">
                  <button className="boton boton-peligro boton-chico" disabled={u.id === yo.id}
                    title={u.id === yo.id ? tr('No puedes eliminar tu propia cuenta') : tr('Eliminar a {0}', { 0: u.nombre })}
                    aria-label={tr('Eliminar a {0}', { 0: u.nombre })} onClick={() => void eliminar(u)}>
                    <Icono nombre="basura" tamano={18} />
                  </button>
                </td>
              </tr>
            ))}
          </Tabla>
          <VerMas paginado={carga} />
          </>
        )}
      </VistaCarga>

      {creando && (
        <ModalNuevoAdmin
          alCerrar={() => setCreando(false)}
          alCrear={async (d) => {
            try {
              await admin.crearAdministrador(d);
              avisos.ok(tr('Administrador {0} creado', { 0: d.nombre }));
              setCreando(false);
              await carga.recargar();
            } catch (e) {
              avisos.error(e);
            }
          }}
        />
      )}
    </>
  );
}

function ModalNuevoAdmin({ alCerrar, alCrear }: {
  alCerrar: () => void;
  alCrear: (d: NuevoAdministrador) => Promise<void>;
}) {
  const [d, setD] = useState<NuevoAdministrador>({ nombre: '', correo: '', contrasena: '', telefono: '' });
  const [intentado, setIntentado] = useState(false);
  const errores: Partial<Record<keyof NuevoAdministrador, string>> = {};
  if (d.nombre.trim().length < 2) errores.nombre = tr('Escribe el nombre');
  if (!/^\S+@\S+\.\S+$/.test(d.correo.trim())) errores.correo = tr('Correo no válido');
  if (d.contrasena.length < 8) errores.contrasena = tr('Mínimo 8 caracteres');
  if (d.telefono.replace(/\D/g, '').length < 7) errores.telefono = tr('Mínimo 7 dígitos');
  const valido = Object.keys(errores).length === 0;

  const enviar = async (e?: FormEvent) => {
    e?.preventDefault();
    setIntentado(true);
    if (valido) await alCrear(d);
  };

  const campo = (k: keyof NuevoAdministrador, etiqueta: string, tipo = 'text', ayuda?: string) => (
    <div className="campo">
      <label htmlFor={`admin-${k}`}>{etiqueta}</label>
      <input id={`admin-${k}`} type={tipo} className={`entrada${intentado && errores[k] ? ' invalida' : ''}`}
        value={d[k]} onChange={(ev) => setD({ ...d, [k]: ev.target.value })}
        autoComplete={tipo === 'password' ? 'new-password' : 'off'} />
      {intentado && errores[k] ? <span className="error-campo">{errores[k]}</span> : ayuda && <span className="ayuda">{ayuda}</span>}
    </div>
  );

  return (
    <div className="fondo-modal" onClick={alCerrar}>
      <form className="modal" role="dialog" aria-modal="true" onClick={(e) => e.stopPropagation()} onSubmit={enviar}>
        <h2>{tr('Nuevo administrador')}</h2>
        <p className="texto-suave" style={{ margin: 0 }}>
          {tr('Tendrá acceso completo al panel. Compártele la contraseña por un medio seguro.')}</p>
        {campo('nombre', tr('Nombre'))}
        {campo('correo', tr('Correo'), 'email')}
        {campo('telefono', tr('Teléfono'), 'tel')}
        {campo('contrasena', tr('Contraseña inicial'), 'password', tr('Mínimo 8 caracteres'))}
        <div className="acciones-modal">
          <button type="button" className="boton boton-texto" style={{ color: 'var(--n600)' }} onClick={alCerrar}>
            {tr('Cancelar')}</button>
          <BotonAccion chico accion={() => enviar()}>{tr('Crear administrador')}</BotonAccion>
        </div>
      </form>
    </div>
  );
}
