# UniArrienda · Web (React)

Versión web con los **dos roles** (estudiante y arrendador), conectada al mismo backend FastAPI que la app Flutter.

**Tecnologías:** React 19 · TypeScript (estricto) · Vite 6 · React Router 7. Sin librerías de componentes: los estilos son CSS propio con los tokens de la guía "Campus".

## Cómo correrla

Requisito: Node.js 18 o superior (`node -v`).

```
cd web
npm install
npm run dev
```

Abre http://localhost:5173. El backend debe estar encendido en http://localhost:8000.

Para apuntar a otro backend, crea un archivo `.env` (copia de `.env.example`):

```
VITE_API_URL=http://localhost:8000
```

| Comando | Qué hace |
|---|---|
| `npm run dev` | Servidor de desarrollo con recarga en caliente |
| `npm run build` | Revisa tipos con TypeScript y genera la versión de producción en `dist/` |
| `npm run preview` | Sirve la versión de producción para probarla |
| `npm run typecheck` | Solo revisa tipos |

## Arquitectura (hexagonal, igual que el backend y Flutter)

```
src/
├── main.tsx                 Raíz de composición: crea el ClienteApi y los adaptadores
├── App.tsx                  Mapa de rutas, protegidas por rol
├── nucleo/                  Configuración (URL del API) y formatos ($, fechas)
├── dominio/                 Entidades, conversión desde JSON, PUERTOS (interfaces) y ErrorApi
├── datos/                   ADAPTADORES de salida: ClienteApi (fetch + JWT) y ApiAuth/ApiInmuebles/ApiSolicitudes
├── aplicacion/              Sesión (Context), inyección de dependencias (Context) y hook useCarga
└── presentacion/            ADAPTADORES de entrada (UI)
    ├── componentes/         Iconos SVG, componentes comunes, avisos y diálogos
    ├── comun/               Login, registro, perfil, detalle de inmueble, reserva y pago
    ├── estudiante/          Inicio, búsqueda, solicitar, mis solicitudes
    └── arrendador/          Panel, mis inmuebles, publicar (6 pasos), solicitudes recibidas
```

Las pantallas piden los repositorios con `useDependencias()` y nunca usan `fetch` directamente.

## Rutas

| Rol | Ruta | Pantalla |
|---|---|---|
| Público | `/login`, `/registro` | Inicio de sesión y registro con rol |
| Ambos | `/inmuebles/:id` | Detalle con galería, visor de fotos, requisitos, mapa y anfitrión |
| Ambos | `/reservas/:idSolicitud` | Reserva y pago (cambia según el rol) |
| Ambos | `/perfil` | Perfil, edición y cerrar sesión |
| Estudiante | `/inicio`, `/buscar` | Inicio y búsqueda con filtros (los filtros quedan en la URL) |
| Estudiante | `/inmuebles/:id/solicitar` | Confirmar requisitos y enviar solicitud |
| Estudiante | `/mis-solicitudes`, `/mis-solicitudes/:id` | Lista y detalle |
| Arrendador | `/panel` | Cifras, solicitudes por revisar e inmuebles |
| Arrendador | `/mis-inmuebles` | Disponibilidad y eliminar |
| Arrendador | `/publicar` | Asistente de 6 pasos con subida de fotos (clic o arrastrar) |
| Arrendador | `/solicitudes`, `/solicitudes/:id` | Lista, aprobar con fecha o rechazar |

## Pagos con Stripe en la web

El estudiante pulsa **Pagar ahora** y Stripe se abre en otra pestaña. La página de la reserva consulta el estado cada 5 segundos mientras el pago está pendiente, y también al volver a la pestaña, así que muestra **Confirmada** en cuanto llega el webhook.

Para que la página de "Pago recibido" cargue tanto en la web como en el emulador, usa `localhost` en el `.env` del backend:

```
STRIPE_URL_EXITO=http://localhost:8000/pagos/exito
STRIPE_URL_CANCELAR=http://localhost:8000/pagos/cancelado
```

y, con el emulador abierto, ejecuta una vez (cada vez que arranques el emulador):

```
adb reverse tcp:8000 tcp:8000
```

Ese comando hace que `localhost:8000` dentro del emulador llegue al backend de tu PC.

## Usuarios de prueba

`laura@uniarrienda.co` (estudiante) · `carlos@uniarrienda.co` y `marta@uniarrienda.co` (arrendadores) · contraseña `clave1234`. En el login hay accesos rápidos.
