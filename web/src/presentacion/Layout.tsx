import { Link, NavLink, Navigate, Outlet } from 'react-router-dom';
import { useSesion } from '../aplicacion/sesion';
import { NOMBRE_ROL, type Rol } from '../dominio/modelos';
import { iniciales } from '../nucleo/formato';
import { Preferencias } from './componentes/Preferencias';
import { Icono, type NombreIcono } from './componentes/Icono';

import { tr } from '../nucleo/i18n';
const MENUS: Record<Rol, { a: string; texto: string; corto: string; icono: NombreIcono }[]> = {
  estudiante: [
    { a: '/inicio', texto: 'Inicio', corto: 'Inicio', icono: 'casa' },
    { a: '/buscar', texto: 'Buscar', corto: 'Buscar', icono: 'buscar' },
    { a: '/mis-solicitudes', texto: 'Mis solicitudes', corto: 'Solicitudes', icono: 'documento' },
  ],
  arrendador: [
    { a: '/panel', texto: 'Panel', corto: 'Panel', icono: 'panel' },
    { a: '/mis-inmuebles', texto: 'Mis inmuebles', corto: 'Inmuebles', icono: 'edificio' },
    { a: '/solicitudes', texto: 'Solicitudes', corto: 'Solicitudes', icono: 'bandeja' },
  ],
  administrador: [
    { a: '/admin', texto: 'Resumen', corto: 'Resumen', icono: 'panel' },
    { a: '/admin/usuarios', texto: 'Usuarios', corto: 'Usuarios', icono: 'persona' },
    { a: '/admin/inmuebles', texto: 'Inmuebles', corto: 'Inmuebles', icono: 'edificio' },
    { a: '/admin/actividad', texto: 'Actividad', corto: 'Actividad', icono: 'recibo' },
  ],
};

const INICIO: Record<Rol, string> = { estudiante: '/inicio', arrendador: '/panel', administrador: '/admin' };

/** Estructura de las páginas con sesión: encabezado con el menú del rol y, en móvil, barra inferior. */
export function Layout() {
  const { usuario } = useSesion();
  if (!usuario) return <Navigate to="/login" replace />;
  const menu = MENUS[usuario.rol];
  const clase = ({ isActive }: { isActive: boolean }) => (isActive ? 'activo' : undefined);

  return (
    <>
      <header className="encabezado">
        <div className="contenedor">
          <Link to="/" className="marca">
            <img src="/logo.svg" alt="" /> {tr('UniArrienda')}</Link>
          <nav className="nav" aria-label={tr('Principal')}>
            {menu.map((m) => (
              <NavLink key={m.a} to={m.a} end={m.a === '/admin'} className={clase}>
                <Icono nombre={m.icono} tamano={18} /> {tr(m.texto)}
              </NavLink>
            ))}
          </nav>
          <Preferencias />
          <NavLink to="/perfil" className="usuario-menu">
            <span className="nombre-usuario">{usuario.nombre.split(' ')[0]}</span>
            <span className="rol-chip">{tr(NOMBRE_ROL[usuario.rol])}</span>
            <span className="avatar avatar-chico">{iniciales(usuario.nombre)}</span>
          </NavLink>
        </div>
      </header>

      <main className="principal">
        <div className="contenedor">
          <Outlet />
        </div>
      </main>

      <nav className="nav-movil" aria-label={tr('Principal móvil')}>
        {[...menu, { a: '/perfil', texto: 'Perfil', corto: 'Perfil', icono: 'persona' as NombreIcono }].map((m) => (
          <NavLink key={m.a} to={m.a} end={m.a === '/admin'} className={clase}>
            <Icono nombre={m.icono} tamano={20} />
            {tr(m.corto)}
          </NavLink>
        ))}
      </nav>
    </>
  );
}

/** Restringe una ruta a un rol; si no corresponde, manda al inicio del rol del usuario. */
export function SoloRol({ rol }: { rol: Rol }) {
  const { usuario } = useSesion();
  if (!usuario) return <Navigate to="/login" replace />;
  if (usuario.rol !== rol) return <Navigate to="/" replace />;
  return <Outlet />;
}

export function InicioSegunRol() {
  const { usuario } = useSesion();
  if (!usuario) return <Navigate to="/login" replace />;
  return <Navigate to={INICIO[usuario.rol]} replace />;
}
