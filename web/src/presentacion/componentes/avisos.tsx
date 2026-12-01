import { createContext, useCallback, useContext, useMemo, useRef, useState, type ReactNode } from 'react';
import { textoError } from '../../dominio/errores';

import { tr } from '../../nucleo/i18n';
// Avisos emergentes (toasts) y diálogo de confirmación, disponibles en toda la app.

interface Toast {
  id: number;
  tipo: 'ok' | 'error';
  texto: string;
}

interface Confirmacion {
  titulo: string;
  mensaje: string;
  si?: string;
  peligro?: boolean;
}

interface Avisos {
  ok(texto: string): void;
  error(e: unknown): void;
  confirmar(c: Confirmacion): Promise<boolean>;
}

const ContextoAvisos = createContext<Avisos | null>(null);

export function ProveedorAvisos({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const [dialogo, setDialogo] = useState<Confirmacion | null>(null);
  const resolver = useRef<((v: boolean) => void) | null>(null);
  const siguiente = useRef(1);

  const mostrar = useCallback((tipo: Toast['tipo'], texto: string) => {
    const id = siguiente.current++;
    setToasts((t) => [...t.slice(-2), { id, tipo, texto }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 4000);
  }, []);

  const cerrar = (v: boolean) => {
    resolver.current?.(v);
    resolver.current = null;
    setDialogo(null);
  };

  const valor = useMemo<Avisos>(
    () => ({
      ok: (texto) => mostrar('ok', texto),
      error: (e) => mostrar('error', textoError(e)),
      confirmar: (c) =>
        new Promise<boolean>((res) => {
          resolver.current = res;
          setDialogo(c);
        }),
    }),
    [mostrar],
  );

  return (
    <ContextoAvisos.Provider value={valor}>
      {children}
      <div className="zona-toasts" role="status" aria-live="polite">
        {toasts.map((t) => (
          <div key={t.id} className={`toast toast-${t.tipo}`}>{t.texto}</div>
        ))}
      </div>
      {dialogo && (
        <div className="fondo-modal" onClick={() => cerrar(false)}>
          <div className="modal" role="dialog" aria-modal="true" onClick={(e) => e.stopPropagation()}>
            <h2>{dialogo.titulo}</h2>
            <p className="texto-suave" style={{ margin: 0 }}>{dialogo.mensaje}</p>
            <div className="acciones-modal">
              <button className="boton boton-texto" style={{ color: 'var(--n600)' }} onClick={() => cerrar(false)}>
                {tr('Volver')}</button>
              <button
                className={`boton boton-chico ${dialogo.peligro ? 'boton-primario' : 'boton-primario'}`}
                style={dialogo.peligro ? { background: 'var(--rojo-700)' } : undefined}
                onClick={() => cerrar(true)}
                autoFocus
              >
                {dialogo.si ?? tr('Confirmar')}
              </button>
            </div>
          </div>
        </div>
      )}
    </ContextoAvisos.Provider>
  );
}

export function useAvisos(): Avisos {
  const a = useContext(ContextoAvisos);
  if (!a) throw new Error('Falta ProveedorAvisos');
  return a;
}
