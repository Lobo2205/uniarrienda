import { useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { useSesion } from '../../aplicacion/sesion';
import { useAvisos } from '../componentes/avisos';
import { useCaptcha } from '../componentes/Captcha';
import { Chip } from '../componentes/comunes';
import { Preferencias } from '../componentes/Preferencias';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** Columna de marca compartida por login y registro. */
export function LadoMarca() {
  return (
    <aside className="lado-marca">
      <div className="marca" style={{ color: 'var(--n0)' }}>
        <img src="/logo.svg" alt="" style={{ background: 'var(--n0)', borderRadius: 10 }} /> {tr('UniArrienda')}</div>
      <div>
        <h1>
          {tr('Vivienda cerca de tu universidad')}<span className="punto-amarillo">.</span>
        </h1>
        <p style={{ opacity: 0.85, maxWidth: 420, fontSize: 16 }}>
          {tr('Estudiantes encuentran dónde vivir y arrendadores publican, aprueban y cobran el primer mes en un solo lugar.')}</p>
      </div>
      <div className="fila envolver" style={{ gap: 20, opacity: 0.9, fontSize: 14 }}>
        <span className="fila" style={{ gap: 6 }}><Icono nombre="buscar" tamano={18} /> {tr('Busca y filtra')}</span>
        <span className="fila" style={{ gap: 6 }}><Icono nombre="documento" tamano={18} /> {tr('Solicita')}</span>
        <span className="fila" style={{ gap: 6 }}><Icono nombre="tarjeta" tamano={18} /> {tr('Paga seguro')}</span>
      </div>
    </aside>
  );
}

/** C02 · Iniciar sesión (ambos roles). */
export function Login() {
  const { ingresar } = useSesion();
  const avisos = useAvisos();
  const [correo, setCorreo] = useState('');
  const [clave, setClave] = useState('');
  const [ver, setVer] = useState(false);
  const [ocupado, setOcupado] = useState(false);
  const [errores, setErrores] = useState<{ correo?: string; clave?: string; captcha?: string }>({});
  const captcha = useCaptcha();

  const enviar = async (e: FormEvent) => {
    e.preventDefault();
    const err: typeof errores = {};
    if (!correo.includes('@')) err.correo = tr('Escribe un correo válido');
    if (!clave) err.clave = tr('Escribe tu contraseña');
    if (!captcha.listo) err.captcha = tr('Confirma que no eres un robot');
    setErrores(err);
    if (Object.keys(err).length) return;
    setOcupado(true);
    try {
      await ingresar(correo.trim(), clave, captcha.token);
    } catch (ex) {
      avisos.error(ex);
      captcha.reiniciar();
      setOcupado(false);
    }
  };

  const demo = (c: string) => {
    setCorreo(c);
    setClave('clave1234');
    setErrores({});
  };

  return (
    <div className="pantalla-auth">
      <Preferencias />
      <LadoMarca />
      <div className="lado-formulario">
        <form className="formulario-auth" onSubmit={enviar} noValidate>
          <div>
            <h2 className="titulo-pagina">{tr('Bienvenido de nuevo')}</h2>
            <p className="subtitulo-pagina">{tr('Inicia sesión para continuar')}</p>
          </div>
          <div className="campo">
            <label htmlFor="correo">{tr('Correo')}</label>
            <div className="entrada-icono">
              <Icono nombre="correo" tamano={18} />
              <input id="correo" className={`entrada${errores.correo ? ' invalida' : ''}`} type="email"
                autoComplete="email" value={correo} onChange={(e) => setCorreo(e.target.value)} />
            </div>
            {errores.correo && <span className="error-campo">{errores.correo}</span>}
          </div>
          <div className="campo">
            <label htmlFor="clave">{tr('Contraseña')}</label>
            <div className="entrada-icono" style={{ position: 'relative' }}>
              <Icono nombre="candado" tamano={18} />
              <input id="clave" className={`entrada${errores.clave ? ' invalida' : ''}`} type={ver ? 'text' : 'password'}
                autoComplete="current-password" value={clave} onChange={(e) => setClave(e.target.value)}
                style={{ paddingRight: 48 }} />
              <button type="button" className="boton boton-texto" onClick={() => setVer(!ver)}
                aria-label={ver ? tr('Ocultar contraseña') : tr('Ver contraseña')}
                style={{ position: 'absolute', right: 4, top: 4, color: 'var(--n600)' }}>
                <Icono nombre={ver ? 'ocultar' : 'ver'} tamano={18} />
              </button>
            </div>
            {errores.clave && <span className="error-campo">{errores.clave}</span>}
          </div>
          {captcha.widget}
          {errores.captcha && !captcha.listo && <span className="error-campo">{errores.captcha}</span>}
          <button type="submit" className="boton boton-primario boton-bloque" disabled={ocupado}>
            {ocupado ? <span className="girando" /> : tr('Iniciar sesión')}
          </button>
          <p className="texto-suave" style={{ textAlign: 'center', margin: 0 }}>
            {tr('¿No tienes cuenta?')}{' '}<Link to="/registro" style={{ fontWeight: 700 }}>{tr('Regístrate')}</Link>
          </p>
          <div className="tarjeta" style={{ background: 'var(--n50)', borderColor: 'transparent', padding: 16 }}>
            <div className="texto-chico texto-suave" style={{ fontWeight: 700, marginBottom: 10 }}>{tr('Usuarios de prueba')}</div>
            <div className="chips">
              <Chip icono="universidad" onClick={() => demo('laura@uniarrienda.co')}>{tr('Laura · estudiante')}</Chip>
              <Chip icono="llave" onClick={() => demo('carlos@uniarrienda.co')}>{tr('Carlos · arrendador')}</Chip>
              <Chip icono="llave" onClick={() => demo('marta@uniarrienda.co')}>{tr('Marta · arrendadora')}</Chip>
            </div>
          </div>
        </form>
      </div>
    </div>
  );
}
