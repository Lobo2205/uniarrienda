# UniArrienda · App Flutter (estudiante y arrendador)

Una sola app con los dos roles. Según el rol del usuario que inicia sesión, se muestra la navegación del estudiante o la del arrendador.

## Arquitectura (hexagonal también en el cliente)

```
lib/
├── main.dart                 Raíz de composición: conecta puertos con adaptadores (MultiProvider)
├── nucleo/                   Configuración (URL del API), tema "Campus", formatos ($, fechas)
├── dominio/                  Entidades (modelos.dart), errores y PUERTOS (interfaces abstractas)
├── datos/                    ADAPTADORES de salida: ClienteApi (HTTP + JWT) y ApiAuth/ApiInmuebles/ApiSolicitudes
├── aplicacion/               Sesion (ChangeNotifier): estado de autenticación y token persistido
└── presentacion/             ADAPTADORES de entrada (UI)
    ├── widgets/comunes.dart  Componentes de la guía de estilo
    ├── comun/                Login, registro, perfil, detalle de inmueble, reserva y pago
    ├── estudiante/           Inicio, búsqueda + filtros, solicitar, mis solicitudes
    └── arrendador/           Panel, mis inmuebles, publicar (6 pasos), solicitudes recibidas
```

Las pantallas dependen de `RepositorioInmuebles`, `RepositorioSolicitudes` y `RepositorioAuth` (puertos), nunca de `http`. Para hacer pruebas con datos falsos basta otra implementación de los puertos.

## Pantallas implementadas

| Rol | Pantallas |
|---|---|
| Ambos | C02 Login · C03 Registro con rol · Perfil y editar perfil · Detalle de inmueble (galería, especificaciones, requisitos, mapa, anfitrión) · Reserva y pago |
| Estudiante | E01 Inicio · E02–E03 Búsqueda y filtros · E09 Solicitar · E10 Solicitud enviada · E11 Mis solicitudes y detalle · E12–E13 Reserva y pagar con Stripe |
| Arrendador | A01 Panel · A02 Mis inmuebles · A04–A09 Publicar en 6 pasos · A10 Eliminar · A11 Disponibilidad · A13 Solicitudes recibidas · A14 Aprobar con fecha / rechazar · A15 Iniciar pago |

## Cómo correrla

1. Backend encendido escuchando en todas las interfaces:
   ```
   uvicorn app.main:app --reload --host 0.0.0.0
   ```
2. En el `.env` del backend, las URLs de regreso de Stripe deben apuntar a `10.0.2.2`:
   ```
   STRIPE_URL_EXITO=http://10.0.2.2:8000/pagos/exito
   STRIPE_URL_CANCELAR=http://10.0.2.2:8000/pagos/cancelado
   ```
3. `stripe listen --forward-to localhost:8000/pagos/webhook --events checkout.session.completed,checkout.session.expired,checkout.session.async_payment_failed`
4. Emulador abierto y luego:
   ```
   flutter pub get
   flutter run
   ```

Celular físico en el mismo wifi: `flutter run --dart-define=API_URL=http://IP_DE_TU_PC:8000`

## Usuarios de prueba (semilla)

`laura@uniarrienda.co` (estudiante) · `carlos@uniarrienda.co` y `marta@uniarrienda.co` (arrendadores) · contraseña `clave1234`.
En el login hay accesos rápidos que llenan el formulario.
