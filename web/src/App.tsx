import { Navigate, Route, Routes } from 'react-router-dom';
import { useSesion } from './aplicacion/sesion';
import { InicioSegunRol, Layout, SoloRol } from './presentacion/Layout';
import { VistaError } from './presentacion/componentes/comunes';
import { DetalleInmueble } from './presentacion/comun/DetalleInmueble';
import { Login } from './presentacion/comun/Login';
import { Perfil } from './presentacion/comun/Perfil';
import { Registro } from './presentacion/comun/Registro';
import { ReservaPagina } from './presentacion/comun/Reserva';
import { Buscar } from './presentacion/estudiante/Buscar';
import { DetalleSolicitudEstudiante } from './presentacion/estudiante/DetalleSolicitudEstudiante';
import { InicioEstudiante } from './presentacion/estudiante/InicioEstudiante';
import { MisSolicitudes } from './presentacion/estudiante/MisSolicitudes';
import { Solicitar } from './presentacion/estudiante/Solicitar';
import { DetalleSolicitudArrendador } from './presentacion/arrendador/DetalleSolicitudArrendador';
import { MisInmuebles } from './presentacion/arrendador/MisInmuebles';
import { Panel } from './presentacion/arrendador/Panel';
import { Publicar } from './presentacion/arrendador/Publicar';
import { SolicitudesRecibidas } from './presentacion/arrendador/SolicitudesRecibidas';
import { ActividadAdmin } from './presentacion/admin/ActividadAdmin';
import { InmueblesAdmin } from './presentacion/admin/InmueblesAdmin';
import { ResumenAdmin } from './presentacion/admin/ResumenAdmin';
import { UsuariosAdmin } from './presentacion/admin/UsuariosAdmin';

import { tr } from './nucleo/i18n';
/** Mapa de rutas. Las del estudiante, el arrendador y el administrador están protegidas por rol. */
export function App() {
  const { iniciando, errorInicio, reintentar, usuario } = useSesion();

  if (iniciando) {
    return (
      <div className="arranque">
        <img src="/logo.svg" alt="" width={72} height={72} />
        <strong style={{ fontSize: 26 }}>{tr('UniArrienda')}</strong>
        <div className="cargador" />
      </div>
    );
  }
  if (errorInicio) return <VistaError mensaje={errorInicio} alReintentar={reintentar} />;

  return (
    <Routes>
      <Route path="/login" element={usuario ? <Navigate to="/" replace /> : <Login />} />
      <Route path="/registro" element={usuario ? <Navigate to="/" replace /> : <Registro />} />

      <Route element={<Layout />}>
        <Route index element={<InicioSegunRol />} />
        <Route path="/inmuebles/:id" element={<DetalleInmueble />} />
        <Route path="/reservas/:idSolicitud" element={<ReservaPagina />} />
        <Route path="/perfil" element={<Perfil />} />

        <Route element={<SoloRol rol="estudiante" />}>
          <Route path="/inicio" element={<InicioEstudiante />} />
          <Route path="/buscar" element={<Buscar />} />
          <Route path="/inmuebles/:id/solicitar" element={<Solicitar />} />
          <Route path="/mis-solicitudes" element={<MisSolicitudes />} />
          <Route path="/mis-solicitudes/:id" element={<DetalleSolicitudEstudiante />} />
        </Route>

        <Route element={<SoloRol rol="arrendador" />}>
          <Route path="/panel" element={<Panel />} />
          <Route path="/mis-inmuebles" element={<MisInmuebles />} />
          <Route path="/publicar" element={<Publicar />} />
          <Route path="/solicitudes" element={<SolicitudesRecibidas />} />
          <Route path="/solicitudes/:id" element={<DetalleSolicitudArrendador />} />
        </Route>

        <Route element={<SoloRol rol="administrador" />}>
          <Route path="/admin" element={<ResumenAdmin />} />
          <Route path="/admin/usuarios" element={<UsuariosAdmin />} />
          <Route path="/admin/inmuebles" element={<InmueblesAdmin />} />
          <Route path="/admin/actividad" element={<ActividadAdmin />} />
        </Route>
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  );
}
