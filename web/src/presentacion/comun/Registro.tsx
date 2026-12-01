import { useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { useSesion } from '../../aplicacion/sesion';
import type { Rol } from '../../dominio/modelos';

type RolRegistro = Exclude<Rol, 'administrador'>;
import { useAvisos } from '../componentes/avisos';
import { useCaptcha } from '../componentes/Captcha';
import { Preferencias } from '../componentes/Preferencias';
import { Icono, type NombreIcono } from '../componentes/Icono';
import { LadoMarca } from './Login';

import { tr } from '../../nucleo/i18n';
type Campos = 'nombre' | 'correo' | 'telefono' | 'universidad' | 'clave';

/** C03 · Registro con selección de rol. */
export function Registro() {
  const { registrarse } = useSesion();
  const captcha = useCaptcha();
  const [faltaCaptcha, setFaltaCaptcha] = useState(false);
  const avisos = useAvisos();
  const [rol, setRol] = useState<RolRegistro>('estudiante');
  const [v, setV] = useState<Record<Campos, string>>({ nombre: '', correo: '', telefono: '', universidad: '', clave: '' });
  const [errores, setErrores] = useState<Partial<Record<Campos, string>>>({});
  const [ocupado, setOcupado] = useState(false);

  const cambiar = (c: Campos, valor: string) => setV((x) => ({ ...x, [c]: valor }));

  const validar = () => {
    const e: Partial<Record<Campos, string>> = {};
    if (v.nombre.trim().length < 2) e.nombre = tr('Mínimo 2 caracteres');
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v.correo.trim())) e.correo = tr('Escribe un correo válido');
    if (v.telefono.trim().length < 7) e.telefono = tr('Mínimo 7 dígitos');
    if (rol === 'estudiante' && !v.universidad.trim()) e.universidad = tr('Escribe tu universidad');
    if (v.clave.length < 8) e.clave = tr('Mínimo 8 caracteres');
    setErrores(e);
    return Object.keys(e).length === 0;
  };

  const enviar = async (ev: FormEvent) => {
    ev.preventDefault();
    if (!validar()) return;
    if (!captcha.listo) {
      setFaltaCaptcha(true);
      return;
    }
    setOcupado(true);
    try {
      await registrarse({
        nombre: v.nombre.trim(),
        correo: v.correo.trim(),
        contrasena: v.clave,
        telefono: v.telefono.trim(),
        rol,
        universidad: rol === 'estudiante' ? v.universidad.trim() : undefined,
        captchaToken: captcha.token,
      });
      // La sesión cambia y la ruta /registro redirige sola al inicio del rol.
    } catch (e) {
      avisos.error(e);
      captcha.reiniciar();
      setOcupado(false);
    }
  };

  const campo = (c: Campos, etiqueta: string, icono: NombreIcono, tipo = 'text', ayuda?: string) => (
    <div className="campo">
      <label htmlFor={c}>{etiqueta}</label>
      <div className="entrada-icono">
        <Icono nombre={icono} tamano={18} />
        <input id={c} type={tipo} className={`entrada${errores[c] ? ' invalida' : ''}`} value={v[c]}
          onChange={(e) => cambiar(c, e.target.value)} />
      </div>
      {errores[c] ? <span className="error-campo">{errores[c]}</span> : ayuda && <span className="ayuda">{ayuda}</span>}
    </div>
  );

  const opcion = (valor: RolRegistro, titulo: string, detalle: string, icono: NombreIcono) => (
    <button type="button" className={`opcion-rol${rol === valor ? ' activo' : ''}`} onClick={() => setRol(valor)}
      aria-pressed={rol === valor}>
      <Icono nombre={icono} tamano={22} />
      <strong>{titulo}</strong>
      <span className="texto-chico texto-suave">{detalle}</span>
    </button>
  );

  return (
    <div className="pantalla-auth">
      <Preferencias />
      <LadoMarca />
      <div className="lado-formulario">
        <form className="formulario-auth" onSubmit={enviar} noValidate>
          <div>
            <h2 className="titulo-pagina">{tr('Crear cuenta')}</h2>
            <p className="subtitulo-pagina">{tr('¿Cómo vas a usar UniArrienda?')}</p>
          </div>
          <div className="fila" style={{ alignItems: 'stretch' }}>
            {opcion('estudiante', tr('Estudiante'), tr('Busco dónde vivir'), 'universidad')}
            {opcion('arrendador', tr('Arrendador'), tr('Quiero publicar'), 'llave')}
          </div>
          {campo('nombre', tr('Nombre completo'), 'persona')}
          {campo('correo', tr('Correo'), 'correo', 'email')}
          {campo('telefono', tr('Teléfono'), 'telefono', 'tel')}
          {rol === 'estudiante' && campo('universidad', tr('Universidad'), 'universidad')}
          {campo('clave', tr('Contraseña'), 'candado', 'password', tr('Mínimo 8 caracteres'))}
          {captcha.widget}
          {faltaCaptcha && !captcha.listo && <span className="error-campo">{tr('Confirma que no eres un robot')}</span>}
          <button type="submit" className="boton boton-primario boton-bloque" disabled={ocupado}>
            {ocupado ? <span className="girando" /> : tr('Crear cuenta')}
          </button>
          <p className="texto-suave" style={{ textAlign: 'center', margin: 0 }}>
            {tr('¿Ya tienes cuenta?')}{' '}<Link to="/login" style={{ fontWeight: 700 }}>{tr('Inicia sesión')}</Link>
          </p>
        </form>
      </div>
    </div>
  );
}
