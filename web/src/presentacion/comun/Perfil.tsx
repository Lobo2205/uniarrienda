import { useState, type FormEvent } from 'react';
import { useSesion, useUsuario } from '../../aplicacion/sesion';
import { NOMBRE_ROL } from '../../dominio/modelos';
import { URL_API } from '../../nucleo/config';
import { iniciales } from '../../nucleo/formato';
import { useAvisos } from '../componentes/avisos';
import { ListaDatos } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** E14 / A17 · Perfil (ambos roles), con edición en la misma página. */
export function Perfil() {
  const u = useUsuario();
  const { actualizarPerfil, salir } = useSesion();
  const avisos = useAvisos();
  const [editando, setEditando] = useState(false);
  const [nombre, setNombre] = useState(u.nombre);
  const [telefono, setTelefono] = useState(u.telefono);
  const [universidad, setUniversidad] = useState(u.universidad ?? '');
  const [ocupado, setOcupado] = useState(false);

  const guardar = async (e: FormEvent) => {
    e.preventDefault();
    if (nombre.trim().length < 2 || telefono.trim().length < 7) {
      avisos.error(new Error('Revisa el nombre (mínimo 2 caracteres) y el teléfono (mínimo 7 dígitos).'));
      return;
    }
    setOcupado(true);
    try {
      await actualizarPerfil({
        nombre: nombre.trim(),
        telefono: telefono.trim(),
        universidad: u.rol === 'estudiante' ? universidad.trim() : null,
      });
      avisos.ok(tr('Perfil actualizado'));
      setEditando(false);
    } catch (ex) {
      avisos.error(ex);
    } finally {
      setOcupado(false);
    }
  };

  const cerrarSesion = async () => {
    if (await avisos.confirmar({ titulo: tr('Cerrar sesión'), mensaje: tr('¿Seguro que quieres salir?'), si: tr('Salir') })) salir();
  };

  return (
    <div style={{ maxWidth: 560, margin: '0 auto' }} className="pila">
      <div className="tarjeta pila" style={{ alignItems: 'center', textAlign: 'center', padding: 32 }}>
        <div className="avatar avatar-grande">{iniciales(u.nombre)}</div>
        <div>
          <h1 style={{ fontSize: 24, fontWeight: 800 }}>{u.nombre}</h1>
          <span className="rol-chip" style={{ display: 'inline-block', marginTop: 6 }}>
            {tr(NOMBRE_ROL[u.rol])}
          </span>
        </div>
      </div>

      {editando ? (
        <form className="tarjeta pila" onSubmit={guardar}>
          <h2 className="titulo-seccion" style={{ margin: 0 }}>{tr('Editar perfil')}</h2>
          <div className="campo">
            <label htmlFor="nombre">{tr('Nombre completo')}</label>
            <input id="nombre" className="entrada" value={nombre} onChange={(e) => setNombre(e.target.value)} />
          </div>
          <div className="campo">
            <label htmlFor="telefono">{tr('Teléfono')}</label>
            <input id="telefono" className="entrada" value={telefono} onChange={(e) => setTelefono(e.target.value)} />
          </div>
          {u.rol === 'estudiante' && (
            <div className="campo">
              <label htmlFor="universidad">{tr('Universidad')}</label>
              <input id="universidad" className="entrada" value={universidad} onChange={(e) => setUniversidad(e.target.value)} />
            </div>
          )}
          <div className="fila" style={{ justifyContent: 'flex-end' }}>
            <button type="button" className="boton boton-texto" style={{ color: 'var(--n600)' }} onClick={() => setEditando(false)}>
              {tr('Cancelar')}</button>
            <button type="submit" className="boton boton-primario" disabled={ocupado}>
              {ocupado ? <span className="girando" /> : tr('Guardar cambios')}
            </button>
          </div>
        </form>
      ) : (
        <div className="tarjeta">
          <ListaDatos
            filas={[
              { etiqueta: tr('Correo'), valor: u.correo },
              { etiqueta: tr('Teléfono'), valor: u.telefono },
              ...(u.rol === 'estudiante' ? [{ etiqueta: tr('Universidad'), valor: u.universidad ?? '—' }] : []),
            ]}
          />
        </div>
      )}

      {!editando && (
        <button className="boton boton-secundario boton-bloque" onClick={() => setEditando(true)}>
          <Icono nombre="editar" tamano={18} /> {tr('Editar perfil')}</button>
      )}
      <button className="boton boton-peligro" style={{ alignSelf: 'center' }} onClick={cerrarSesion}>
        <Icono nombre="salir" tamano={18} /> {tr('Cerrar sesión')}</button>
      <p className="texto-suave texto-chico" style={{ textAlign: 'center', margin: 0 }}>{tr('Servidor:')}{' '}{URL_API}</p>
    </div>
  );
}
