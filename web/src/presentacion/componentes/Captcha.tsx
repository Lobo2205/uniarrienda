import { useEffect, useRef, useState, type ReactNode } from 'react';
import { useDependencias } from '../../aplicacion/dependencias';
import type { ConfigCaptcha } from '../../dominio/modelos';

// Captcha con Cloudflare Turnstile. El backend dice si está activo y con qué clave (GET /captcha/config);
// así la clave vive en un solo lugar (.env del backend) y en desarrollo se puede apagar.

interface ApiTurnstile {
  render(el: HTMLElement, opciones: Record<string, unknown>): string;
  remove(id: string): void;
}
declare global {
  interface Window {
    turnstile?: ApiTurnstile;
  }
}

const SCRIPT = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';
let cargando: Promise<void> | null = null;

function cargarScript(): Promise<void> {
  if (window.turnstile) return Promise.resolve();
  cargando ??= new Promise<void>((ok, mal) => {
    const s = document.createElement('script');
    s.src = SCRIPT;
    s.async = true;
    s.onload = () => ok();
    s.onerror = () => {
      cargando = null;
      mal(new Error('No se pudo cargar el captcha. Revisa tu conexión.'));
    };
    document.head.appendChild(s);
  });
  return cargando;
}

export interface EstadoCaptcha {
  /** true si se puede enviar el formulario (captcha resuelto o apagado). */
  listo: boolean;
  token: string | null;
  /** El widget para poner en el formulario (null si el captcha está apagado). */
  widget: ReactNode;
  /** Los tokens sirven una sola vez: después de un intento fallido hay que pedir otro. */
  reiniciar(): void;
}

export function useCaptcha(): EstadoCaptcha {
  const { auth } = useDependencias();
  const [config, setConfig] = useState<ConfigCaptcha | null>(null);
  const [token, setToken] = useState<string | null>(null);
  const [vuelta, setVuelta] = useState(0);

  useEffect(() => {
    auth.configCaptcha().then(setConfig).catch(() => setConfig({ activo: false, claveSitio: null }));
  }, [auth]);

  const activo = !!(config?.activo && config.claveSitio);
  return {
    listo: !activo || !!token,
    token,
    widget: activo ? <WidgetTurnstile key={vuelta} clave={config!.claveSitio!} alToken={setToken} /> : null,
    reiniciar: () => {
      setToken(null);
      setVuelta((n) => n + 1);
    },
  };
}

function WidgetTurnstile({ clave, alToken }: { clave: string; alToken: (t: string | null) => void }) {
  const caja = useRef<HTMLDivElement>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let vivo = true;
    let id: string | undefined;
    cargarScript()
      .then(() => {
        if (!vivo || !caja.current || !window.turnstile) return;
        id = window.turnstile.render(caja.current, {
          sitekey: clave,
          language: document.documentElement.lang || 'es',
          theme: document.documentElement.dataset.tema === 'oscuro' ? 'dark' : 'light',
          callback: (t: string) => alToken(t),
          'expired-callback': () => alToken(null),
          'error-callback': () => alToken(null),
        });
      })
      .catch((e: Error) => vivo && setError(e.message));
    return () => {
      vivo = false;
      if (id && window.turnstile) window.turnstile.remove(id);
    };
  }, [clave, alToken]);

  return (
    <div className="campo-captcha">
      <div ref={caja} />
      {error && <span className="error-campo">{error}</span>}
    </div>
  );
}
