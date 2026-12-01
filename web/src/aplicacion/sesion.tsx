import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { ErrorApi, textoError } from '../dominio/errores';
import type { DatosRegistro, Usuario } from '../dominio/modelos';
import type { Sesion as DatosSesion } from '../dominio/puertos';
import { useDependencias } from './dependencias';

const CLAVE_TOKEN = 'ua_token';

interface EstadoSesion {
  usuario: Usuario | null;
  iniciando: boolean;
  errorInicio: string | null;
  reintentar(): Promise<void>;
  ingresar(correo: string, contrasena: string, captcha?: string | null): Promise<void>;
  registrarse(datos: DatosRegistro): Promise<void>;
  actualizarPerfil(datos: { nombre: string; telefono: string; universidad: string | null }): Promise<void>;
  salir(): void;
}

const ContextoSesion = createContext<EstadoSesion | null>(null);

/** Estado de autenticación: quién está conectado y con qué token (guardado en localStorage). */
export function ProveedorSesion({ children }: { children: ReactNode }) {
  const { auth } = useDependencias();
  const [usuario, setUsuario] = useState<Usuario | null>(null);
  const [iniciando, setIniciando] = useState(true);
  const [errorInicio, setErrorInicio] = useState<string | null>(null);

  /** Al abrir la web: si hay un token guardado, recupera el perfil. */
  const iniciar = useCallback(async () => {
    setIniciando(true);
    setErrorInicio(null);
    const token = leerToken();
    if (token) {
      auth.establecerToken(token);
      try {
        setUsuario(await auth.perfil());
      } catch (e) {
        if (e instanceof ErrorApi && e.noAutorizado) {
          // Token vencido: se borra y se pide login.
          borrarToken();
          auth.establecerToken(null);
        } else {
          // Sin conexión: se conserva el token y se ofrece reintentar.
          setErrorInicio(textoError(e));
        }
      }
    }
    setIniciando(false);
  }, [auth]);

  useEffect(() => {
    void iniciar();
  }, [iniciar]);

  const guardar = useCallback(
    (s: DatosSesion) => {
      try {
        localStorage.setItem(CLAVE_TOKEN, s.token);
      } catch {
        /* navegador sin almacenamiento: la sesión dura mientras la pestaña esté abierta */
      }
      auth.establecerToken(s.token);
      setUsuario(s.usuario);
      setErrorInicio(null);
    },
    [auth],
  );

  const valor = useMemo<EstadoSesion>(
    () => ({
      usuario,
      iniciando,
      errorInicio,
      reintentar: iniciar,
      ingresar: async (correo, contrasena, captcha) => guardar(await auth.iniciarSesion(correo, contrasena, captcha)),
      registrarse: async (datos) => guardar(await auth.registrarse(datos)),
      actualizarPerfil: async (datos) => setUsuario(await auth.actualizarPerfil(datos)),
      salir: () => {
        borrarToken();
        auth.establecerToken(null);
        setUsuario(null);
      },
    }),
    [usuario, iniciando, errorInicio, iniciar, guardar, auth],
  );

  return <ContextoSesion.Provider value={valor}>{children}</ContextoSesion.Provider>;
}

export function useSesion(): EstadoSesion {
  const s = useContext(ContextoSesion);
  if (!s) throw new Error('Falta ProveedorSesion');
  return s;
}

/** Usuario conectado (solo dentro de rutas protegidas). */
export function useUsuario(): Usuario {
  const u = useSesion().usuario;
  if (!u) throw new Error('No hay usuario conectado');
  return u;
}

function leerToken(): string | null {
  try {
    return localStorage.getItem(CLAVE_TOKEN);
  } catch {
    return null;
  }
}

function borrarToken(): void {
  try {
    localStorage.removeItem(CLAVE_TOKEN);
  } catch {
    /* sin almacenamiento */
  }
}
