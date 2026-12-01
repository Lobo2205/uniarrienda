import { usePreferencias } from '../../aplicacion/preferencias';
import { tr } from '../../nucleo/i18n';
import { Icono } from './Icono';

/** Interruptores de tema (claro/oscuro) e idioma (ES/EN). Van en el encabezado y en login/registro. */
export function Preferencias() {
  const { tema, idioma, cambiarTema, cambiarIdioma } = usePreferencias();
  const oscuro = tema === 'oscuro';
  return (
    <div className="preferencias">
      <button type="button" className="boton-pref" onClick={cambiarTema} role="switch" aria-checked={oscuro}
        aria-label={tr('Modo oscuro')} title={oscuro ? tr('Cambiar a modo claro') : tr('Cambiar a modo oscuro')}>
        <Icono nombre={oscuro ? 'sol' : 'luna'} tamano={18} />
      </button>
      <button type="button" className="boton-pref" onClick={cambiarIdioma}
        aria-label={tr('Cambiar idioma')} title={idioma === 'es' ? 'Switch to English' : 'Cambiar a español'}>
        <Icono nombre="idioma" tamano={16} />
        <span aria-hidden="true">{idioma === 'es' ? 'ES' : 'EN'}</span>
      </button>
    </div>
  );
}
