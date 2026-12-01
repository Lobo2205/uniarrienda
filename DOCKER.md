# UniArrienda con Docker

Con Docker, todo el sistema (base de datos, backend y web) arranca con **un solo comando**, en cualquier
computador que tenga Docker Desktop, sin instalar Python, Node ni PostgreSQL.

## Arrancar

Desde la carpeta del proyecto (donde está `docker-compose.yml`):

```
docker compose up --build
```

La primera vez tarda unos minutos (descarga las imágenes base y compila). Cuando veas el backend
"healthy", abre:

| Qué | Dirección |
|---|---|
| Web | http://localhost:3000 |
| Documentación de la API | http://localhost:8000/docs |
| Base de datos (pgAdmin) | localhost, puerto **5433**, usuario `postgres`, clave `postgres`, base `uniarrienda` |

Usuarios: `laura@uniarrienda.co` (estudiante), `carlos@uniarrienda.co` (arrendador),
`angel@uniarrienda.co` (administrador). Clave de todos: `clave1234`.

La app de Flutter funciona igual: el emulador llega al backend por `10.0.2.2:8000`.

Otros comandos:

```
docker compose ps                 ver qué está corriendo y si está sano
docker compose logs -f backend    ver lo que escribe el backend
docker compose down               apagar todo (los datos se conservan)
docker compose down -v            apagar y BORRAR los datos (base y fotos)
```

> Antes de `docker compose up`, apaga el backend que corre desde VS Code: los dos usan el puerto 8000.

## Qué hay y para qué sirve

| Archivo | Qué hace |
|---|---|
| `docker-compose.yml` | Describe los 3 servicios, cómo se conectan, sus puertos y dónde guardan datos. |
| `backend/Dockerfile` | Receta de la imagen del backend: Python 3.12 + dependencias + carpeta `app`. Al arrancar crea tablas y datos de ejemplo y lanza uvicorn. |
| `web/Dockerfile` | Receta en dos etapas: Node compila React y nginx sirve el resultado (la imagen final no lleva Node). |
| `web/nginx.conf` | Hace que rutas como `/buscar` o `/admin/usuarios` carguen la app de React. |
| `.dockerignore` | Lo que no entra a las imágenes: `.env`, `.venv`, `node_modules`, pruebas. |

Conceptos:
- **Imagen:** paquete con el programa y todo lo que necesita para correr (como un instalador ya armado).
- **Contenedor:** una imagen en ejecución. Aquí hay tres: `db`, `backend` y `web`.
- **Volumen:** carpeta que vive fuera del contenedor, para que los datos no se pierdan al apagarlo.
  Aquí hay dos: `datos_postgres` (la base) y `fotos` (las fotos subidas).
- **Red interna:** dentro de Docker el backend llega a la base por el nombre `db` (no `localhost`).

## Seguridad

- Las claves (Stripe, Gemini, Turnstile, JWT) **no se meten en las imágenes**: el backend las lee al
  arrancar desde `backend/.env` (`env_file` en `docker-compose.yml`). Por eso las imágenes se pueden
  compartir o subir a la nube sin exponer secretos.
- El backend corre con un usuario sin privilegios (`uniarrienda`), no como administrador del sistema.
- `DATABASE_URL` del `.env` se reemplaza dentro de Docker para apuntar al servicio `db`.

## Cargar los 2.000 registros de prueba en la base de Docker

Con Docker corriendo, desde la carpeta `backend` y el entorno de Python activado:

```
set DATABASE_URL=postgresql+psycopg://postgres:postgres@localhost:5433/uniarrienda
python -m pruebas_carga.cargar_en_mi_base
```

## Cómo se verificó

- `docker compose config` valida el archivo de servicios.
- El backend se probó arrancando solo con la carpeta `app` (lo que copia la imagen), con las mismas
  variables que pone Docker: crea los datos de ejemplo y responde el chequeo de salud.
- La web se compiló desde cero con `npm ci` y `VITE_API_URL`, igual que en la imagen.
- La configuración de nginx se validó con un analizador de sintaxis.
