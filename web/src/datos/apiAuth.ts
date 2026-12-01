import { usuarioDesde, type ConfigCaptcha, type DatosRegistro, type Usuario } from '../dominio/modelos';
import type { RepositorioAuth, Sesion } from '../dominio/puertos';
import type { ClienteApi } from './clienteApi';

/* eslint-disable @typescript-eslint/no-explicit-any */

/** Adaptador HTTP de RepositorioAuth: /auth/* y /usuarios/yo. */
export class ApiAuth implements RepositorioAuth {
  constructor(private readonly api: ClienteApi) {}

  establecerToken(token: string | null): void {
    this.api.establecerToken(token);
  }

  private sesion(j: any): Sesion {
    return { token: j.token, usuario: usuarioDesde(j.usuario) };
  }

  async iniciarSesion(correo: string, contrasena: string, captcha?: string | null): Promise<Sesion> {
    return this.sesion(await this.api.post('/auth/login', { correo, contrasena, captcha_token: captcha || undefined }));
  }

  async configCaptcha(): Promise<ConfigCaptcha> {
    const j = await this.api.get<any>('/captcha/config');
    return { activo: !!j.activo, claveSitio: j.clave_sitio ?? null };
  }

  async registrarse({ captchaToken, ...datos }: DatosRegistro): Promise<Sesion> {
    const cuerpo = { ...datos, universidad: datos.universidad?.trim() || undefined, captcha_token: captchaToken || undefined };
    return this.sesion(await this.api.post('/auth/registro', cuerpo));
  }

  async perfil(): Promise<Usuario> {
    return usuarioDesde(await this.api.get('/usuarios/yo'));
  }

  async actualizarPerfil(datos: { nombre: string; telefono: string; universidad: string | null }): Promise<Usuario> {
    return usuarioDesde(await this.api.put('/usuarios/yo', datos));
  }
}
