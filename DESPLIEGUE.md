# Subir UniArrienda a la nube

| Parte | Dónde | Costo |
|---|---|---|
| Base de datos PostgreSQL | Supabase | Gratis |
| Fotos de los inmuebles | Supabase Storage (bucket `fotos`) | Gratis |
| Backend (FastAPI, con el Dockerfile) | Render, servicio web | Gratis |
| Web (React) | Render, sitio estático | Gratis |
| App Android | APK publicado en GitHub (Releases) | Gratis |

Limitaciones del plan gratis:
- El backend de Render **se duerme tras 15 minutos sin uso**. La primera petición después de eso tarda
  alrededor de un minuto en responder. Para la presentación, abre la página unos minutos antes.
- Un proyecto gratis de Supabase puede pausarse si no se usa por varios días. Se reactiva desde su panel.

---

## Paso 0 · Subir el código a GitHub

Render despliega desde tu repositorio. En una terminal CMD, en la carpeta del proyecto:

```
git add -A
git status
git commit -m "Pasos 1 a 7: carga, IA, captcha, tema, idioma, Docker y nube"
git push
```

En `git status` revisa que **no** aparezcan `.env`, `node_modules`, `.venv` ni archivos `.tar.gz`
(están en `.gitignore`).

## Paso 1 · Supabase (base de datos y fotos)

1. Entra a https://supabase.com → **New project**.
   - Nombre: `uniarrienda`
   - Contraseña de la base: inventa una **sin** `@`, `:` ni `/`, y guárdala.
   - Región: **East US (North Virginia)**, la misma zona del backend en Render.
2. **Cadena de conexión:** botón **Connect** (arriba) → **Session pooler** → copia la URI. Se ve así:
   ```
   postgresql://postgres.abcdefgh:[YOUR-PASSWORD]@aws-0-us-east-1.pooler.supabase.com:5432/postgres
   ```
   Cambia `[YOUR-PASSWORD]` por tu contraseña y el inicio `postgresql://` por `postgresql+psycopg://`.
   Ese es tu `DATABASE_URL`.
   > Usa **Session pooler**, no "Direct connection": Render solo sale por IPv4 y la conexión directa
   > de Supabase gratis es IPv6.
3. **Fotos:** menú **Storage** → **New bucket** → nombre `fotos` → activa **Public bucket** → Create.
4. **Claves:** **Project Settings** → **API Keys**:
   - `SUPABASE_URL`: la Project URL, `https://abcdefgh.supabase.co`
   - `SUPABASE_SECRET_KEY`: la **Secret key** (`sb_secret_...`). Es secreta: no la compartas ni la subas.

## Paso 2 · Render (backend y web)

1. Entra a https://render.com con tu cuenta de GitHub.
2. **New** → **Blueprint** → elige el repositorio `uniarrienda`. Render lee `render.yaml` y propone
   dos servicios: `uniarrienda-api` (backend) y `uniarrienda-web` (web).
3. Llena las variables que pide:

   | Variable | Valor |
   |---|---|
   | `DATABASE_URL` | la del paso 1.2 (`postgresql+psycopg://...`) |
   | `URL_PUBLICA` | `https://uniarrienda-api.onrender.com` |
   | `SUPABASE_URL` | la del paso 1.4 |
   | `SUPABASE_SECRET_KEY` | la del paso 1.4 |
   | `VITE_API_URL` (de la web) | `https://uniarrienda-api.onrender.com` |

4. **Apply**. La primera vez tarda unos minutos. Al arrancar, el backend crea las tablas en Supabase y
   los datos de ejemplo (incluido el administrador `angel@uniarrienda.co`).
5. **Revisa la URL real del backend** en Render (arriba, en el servicio `uniarrienda-api`). Si no es
   exactamente `https://uniarrienda-api.onrender.com` (Render agrega letras cuando el nombre ya existe):
   - en `uniarrienda-api` → **Environment**, corrige `URL_PUBLICA`;
   - en `uniarrienda-web` → **Environment**, corrige `VITE_API_URL` y luego
     **Manual Deploy → Clear build cache & deploy** (la web lleva la URL adentro al compilarse).

### Comprobar

- `https://<backend>.onrender.com/docs` muestra la documentación de la API.
- La URL de `uniarrienda-web` abre el login. Entra con `laura@uniarrienda.co` / `clave1234`.
- Como `carlos@uniarrienda.co`, publica un inmueble con una foto. La foto debe quedar en Supabase →
  Storage → `fotos`.

### Opcional: IA, captcha y Stripe en la nube

En `uniarrienda-api` → **Environment** → **Add Environment Variable** (y guarda; Render redespliega solo):

- IA: `GEMINI_API_KEY`
- Captcha: `TURNSTILE_SITE_KEY` y `TURNSTILE_SECRET_KEY`. Con claves reales, agrega en Cloudflare los
  dominios `uniarrienda-web.onrender.com` (web) y `localhost` (la app).
- Stripe: `STRIPE_SECRET_KEY`, `STRIPE_URL_EXITO=https://<backend>.onrender.com/pagos/exito`,
  `STRIPE_URL_CANCELAR=https://<backend>.onrender.com/pagos/cancelado`. En Stripe → Developers →
  Webhooks, crea un endpoint `https://<backend>.onrender.com/pagos/webhook` y pon su secreto en
  `STRIPE_WEBHOOK_SECRET`. Sin estas variables se usa la pasarela de prueba, que funciona igual para la demo.

## Paso 3 · App Android (APK)

En `app_flutter`, con la URL real del backend:

```
flutter build apk --release --dart-define=API_URL=https://uniarrienda-api.onrender.com
```

El archivo queda en `app_flutter\build\app\outputs\flutter-apk\app-release.apk`.

Para compartirlo: en GitHub → tu repositorio → **Releases** → **Draft a new release** → tag `v1.0` →
arrastra el `app-release.apk` → **Publish release**. Cualquiera lo descarga desde ese enlace y lo instala
en Android (el celular pedirá permitir "instalar apps de origen desconocido").

## Paso 4 (opcional) · Los 2.000 registros de prueba en la nube

Desde tu PC, en la carpeta `backend` con el entorno activado (usa tu `DATABASE_URL` de Supabase):

```
set DATABASE_URL=postgresql+psycopg://postgres.abcdefgh:TU_CLAVE@aws-0-us-east-1.pooler.supabase.com:5432/postgres
python -m pruebas_carga.cargar_en_mi_base
```

Tarda más que en local (cada petición viaja a Supabase), pero no duplica si ya están.

## Cómo quedó la arquitectura

- El backend no cambió de lógica para la nube: solo se agregó un **puerto** `AlmacenFotos` con dos
  adaptadores (`AlmacenLocal` en disco y `AlmacenSupabase`). La composición en
  `infraestructura/dependencias.py` elige uno según las variables de entorno.
- Las claves viven en las variables de entorno de Render, nunca en el código ni en GitHub.
- `render.yaml` describe la infraestructura como código: cualquiera puede recrear el despliegue desde
  el repositorio.
