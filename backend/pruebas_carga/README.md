# Pruebas de carga · cómo ejecutarlas

Todo se ejecuta desde la carpeta `backend`, con el entorno virtual activado.

## 1. Preparar

```bat
pip install -r requirements-pruebas.txt
```

Usa una **base de datos aparte** para no llenar tu base normal con 2000 registros. En PostgreSQL (pgAdmin o psql):

```sql
CREATE DATABASE uniarrienda_carga;
```

## 2. Arrancar el backend en modo prueba

En una terminal (CMD), con el entorno activado:

```bat
set DATABASE_URL=postgresql+psycopg://postgres:TU_CLAVE@localhost:5432/uniarrienda_carga
set STRIPE_SECRET_KEY=
set TURNSTILE_SITE_KEY=
set TURNSTILE_SECRET_KEY=
set CONTAR_CONSULTAS=1
python -m app.infraestructura.semilla
uvicorn app.main:app --port 8000 --workers 4
```

- `STRIPE_SECRET_KEY` vacío usa la pasarela falsa, para poder cargar pagos aprobados y rechazados sin tarjeta.
- `CONTAR_CONSULTAS=1` agrega el encabezado `X-Consultas-SQL` a cada respuesta (cuántas consultas hizo).
- No uses `--reload` aquí: con `--workers 4` el backend atiende varias peticiones a la vez, como en producción.

## 3. Ejecutar las pruebas (en otra terminal)

```bat
REM Cargar ~2000 registros (unos 2 minutos)
python -m pruebas_carga.generar_datos --url http://localhost:8000

REM Medir tiempos por endpoint
python -m pruebas_carga.medir --url http://localhost:8000 --etiqueta mi_prueba

REM Intentar romper la app (33 escenarios)
python -m pruebas_carga.romper --url http://localhost:8000 --etiqueta mi_prueba

REM 100 usuarios simultáneos durante 1 minuto, con reporte HTML
locust -f pruebas_carga/locustfile.py --host http://localhost:8000 --headless -u 100 -r 20 -t 1m --csv pruebas_carga/resultados/locust_mi_prueba --html pruebas_carga/resultados/locust_mi_prueba.html
```

Para ver Locust en vivo con gráficas, quita `--headless -u 100 -r 20 -t 1m` y abre http://localhost:8089 en el navegador.

## 4. Ver los resultados

Todo queda en `pruebas_carga/resultados/`. El informe con la comparación antes/después está en `INFORME.md`.

## Usuarios que crea el generador

Contraseña de todos: `clave1234`

| Correo | Para qué |
| --- | --- |
| `carga.estudiante.0@uniarrienda.co` … `carga.estudiante.398@…` | Estudiantes |
| `carga.arrendador.0@uniarrienda.co` … `carga.arrendador.98@…` | Arrendadores |
| `carga.arrendador.grande@uniarrienda.co` | Arrendador con 60 inmuebles y ~290 solicitudes recibidas |
| `carga.estudiante.grande@uniarrienda.co` | Estudiante con 60 solicitudes |

Puedes entrar con ellos a la web o a la app (apuntando a este backend) para ver cómo se comporta con muchos datos.
