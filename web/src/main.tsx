import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { App } from './App';
import { ProveedorDependencias } from './aplicacion/dependencias';
import { ProveedorPreferencias, usePreferencias } from './aplicacion/preferencias';
import { ProveedorSesion } from './aplicacion/sesion';
import { ApiAdmin } from './datos/apiAdmin';
import { ApiAuth } from './datos/apiAuth';
import { ApiIA } from './datos/apiIA';
import { ApiInmuebles } from './datos/apiInmuebles';
import { ApiSolicitudes } from './datos/apiSolicitudes';
import { ClienteApi } from './datos/clienteApi';
import type { Dependencias } from './dominio/puertos';
import { ProveedorAvisos } from './presentacion/componentes/avisos';
import './estilos.css';

// Raíz de composición: aquí (y solo aquí) se decide qué adaptador implementa cada puerto.
const api = new ClienteApi();
const dependencias: Dependencias = {
  auth: new ApiAuth(api),
  inmuebles: new ApiInmuebles(api),
  solicitudes: new ApiSolicitudes(api),
  admin: new ApiAdmin(api),
  ia: new ApiIA(api),
};

/** Al cambiar de idioma se vuelve a montar la app para que todos los textos se redibujen. */
function AppConIdioma() {
  const { idioma } = usePreferencias();
  return <App key={idioma} />;
}

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <ProveedorPreferencias>
    <ProveedorDependencias valor={dependencias}>
      <ProveedorSesion>
        <ProveedorAvisos>
          <BrowserRouter>
            <AppConIdioma />
          </BrowserRouter>
        </ProveedorAvisos>
      </ProveedorSesion>
    </ProveedorDependencias>
    </ProveedorPreferencias>
  </StrictMode>,
);
