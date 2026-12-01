# Pruebas de carga y robustez · UniArrienda

Fecha: 27 de noviembre de 2026 · Base de datos: PostgreSQL 16 · Backend: FastAPI con 4 procesos (uvicorn `--workers 4`) en una máquina de 2 núcleos.

## Resumen

Se cargaron **2004 registros** a través de la API y se intentó romper la aplicación con 33 escenarios y con 100 usuarios simultáneos. Aparecieron **6 tipos de falla**; todas se corrigieron y se volvió a medir con los mismos datos.

| Indicador | Antes | Después |
| --- | ---: | ---: |
| Escenarios de robustez correctos | 14 de 33 | **33 de 33** |
| Solicitudes recibidas (arrendador con 293 solicitudes) | 707 ms · 1442 consultas SQL | **22 ms · 7 consultas SQL** |
| Búsqueda sin filtros | 61 ms · 526 filas · 410 KB | **11 ms · 50 filas · 38 KB** |
| 100 usuarios simultáneos: mediana de respuesta | 840 ms | **17 ms** |
| 100 usuarios simultáneos: peticiones por segundo | 27,9 | **42,2** |
| 100 usuarios simultáneos: peticiones fallidas | 2 | **0** |

## Datos cargados

`generar_datos.py` crea todo llamando a la API, igual que la app; así se prueba el camino completo (rutas → casos de uso → dominio → repositorios → PostgreSQL).

| Entidad | Cantidad | Estados |
| --- | ---: | --- |
| Usuarios | 500 | 400 estudiantes y 100 arrendadores (más el administrador de la semilla) |
| Inmuebles | 600 | publicados, 30 no disponibles y 10 suspendidos por el administrador |
| Solicitudes | 704 | pendientes, 100 aprobadas, 120 rechazadas y 80 canceladas |
| Reservas | 100 | activas, confirmadas (pagadas) y 10 canceladas |
| Pagos | 100 | 40 aprobados, 25 pendientes, 10 rechazados y el resto sin iniciar |
| **Total** | **2004** | |

Además se crean dos usuarios "pesados": un arrendador con 60 inmuebles y unas 290 solicitudes recibidas, y un estudiante con 60 solicitudes.

## Fallas encontradas y corrección

| # | Falla | Cómo se detectó | Causa | Corrección |
| --- | --- | --- | --- | --- |
| 1 | Textos largos respondían **error 500** (barrio de 300 caracteres, dirección, URL de foto, requisito, universidad, nombre) | `romper.py`: 7 escenarios | La API no limitaba el largo y PostgreSQL rechazaba el dato (`value too long for type character varying`) | Límites en los esquemas Pydantic iguales a las columnas; ahora responde 422 con el campo que falló |
| 2 | Se aceptaban datos absurdos: 500 fotos, 1000 requisitos, descripción de 2 MB, latitud 200, precio de 10 billones (este último daba 500) | `romper.py`: 5 escenarios | Sin validación de cantidades ni rangos | Máximo 20 fotos y 20 requisitos, descripción de 5000 caracteres, latitud/longitud en rango, precio hasta 100 millones |
| 3 | **Condiciones de carrera**: 10 registros simultáneos con el mismo correo daban 9 errores 500; 2 solicitudes duplicadas se crearon a la vez; aprobar la misma solicitud 5 veces a la vez daba errores 500 | `romper.py` con peticiones en paralelo | La validación revisaba y luego guardaba; entre las dos cosas entraba otra petición | Índice único parcial `ux_solicitud_activa` y manejo del error de integridad: la segunda petición recibe 409 |
| 4 | **Doble reserva**: se podían aprobar dos solicitudes del mismo inmueble y ambos estudiantes podían pagar | `romper.py` | Faltaba la regla de negocio | Nueva regla en `AprobarSolicitud` (409 si ya hay una reserva en curso) y índice único parcial `ux_reserva_vigente` para el caso simultáneo |
| 5 | **Sin paginación**: la búsqueda y las listas del administrador traían toda la base (526 inmuebles, 410 KB) | `medir.py` | Las consultas no tenían límite | Parámetros `limite` y `desplazamiento`, total en el encabezado `X-Total-Count` y botón "Ver más" en la web y la app |
| 6 | **N+1 consultas**: "Solicitudes recibidas" hacía 1442 consultas SQL para 293 filas (707 ms; hasta 36 s con 100 usuarios) | `medir.py` con el contador `X-Consultas-SQL` | Por cada solicitud se buscaba aparte el inmueble, el estudiante y la reserva | Se cargan los tres en 3 consultas fijas (`buscar_varios`, `buscar_por_solicitudes`) |

## Hallazgo aceptado (no es una falla)

El **inicio de sesión** tarda unos 10 segundos cuando entran 100 usuarios en el mismo instante. Es el costo de **bcrypt**, el algoritmo que protege las contraseñas: está diseñado para ser lento y así dificultar que alguien las adivine por fuerza bruta. Bajar ese costo debilitaría la seguridad. En producción se resuelve con más procesadores o limitando los intentos por segundo; en el uso normal (cada usuario inicia sesión una vez) no se nota.

## Resultados detallados

### Tiempos con la base llena (`medir.py`, 15 peticiones por endpoint)

| Endpoint | Antes (ms) | Después (ms) | Filas | Tamaño (KB) | Consultas SQL |
| --- | ---: | ---: | --- | --- | --- |
| Búsqueda sin filtros | 61,3 | 10,8 | 526 → 50 | 410 → 38 | 5 → 4 |
| Búsqueda con filtros | 20,5 | 10,4 | 167 → 50 | 131 → 39 | 3 → 4 |
| Búsqueda por texto | 13,2 | 13,1 | 69 → 50 | 54 → 39 | 3 → 4 |
| Mis inmuebles (arrendador con 60) | 12,1 | 12,1 | 68 | 54 | 4 |
| Solicitudes recibidas (arrendador grande) | **707,1** | **22,3** | 293 | 108 | **1442 → 7** |
| Mis solicitudes (estudiante con 60) | 145,9 | 15,7 | 58 | 21 | 292 → 7 |
| Admin · usuarios | 15,2 | 6,2 | 504 → 100 | 103 → 20 | 2 → 3 |
| Admin · inmuebles | 51,2 | 14,1 | 606 → 100 | 195 → 32 | 2 → 3 |
| Admin · solicitudes | 14,7 | 8,5 | 694 → 100 | 182 → 26 | 2 → 3 |

### 100 usuarios simultáneos durante 1 minuto (`locustfile.py`)

70 % estudiantes, 25 % arrendadores y 5 % administradores.

| Endpoint | Mediana antes | Mediana después | Máximo antes | Máximo después |
| --- | ---: | ---: | ---: | ---: |
| Búsqueda sin filtros | 1400 ms | 19 ms | 11,3 s | 6,1 s |
| Solicitudes recibidas | 1000 ms | 23 ms | **36,2 s** | 4,4 s |
| Todas las peticiones | 840 ms | 17 ms | — | — |

Los máximos que quedan coinciden con el momento en que los 100 usuarios inician sesión a la vez (ver hallazgo aceptado).

## Archivos de evidencia (`pruebas_carga/resultados/`)

| Archivo | Qué contiene |
| --- | --- |
| `generacion_antes.json`, `generacion_despues.json` | Registros creados, tiempo y errores de cada carga |
| `medicion_antes.md`, `medicion_despues.md` (y `.json`) | Tabla de tiempos, filas, tamaño y consultas SQL por endpoint |
| `romper_antes.md`, `romper_despues.md` (y `.json`) | Los 33 escenarios con lo esperado, lo obtenido y si pasó |
| `locust_antes.html`, `locust_despues.html` | Reportes de Locust con gráficas (se abren en el navegador) |
| `locust_*_stats.csv`, `locust_*_stats_history.csv` | Datos crudos de Locust por endpoint y por segundo |

Las correcciones quedaron protegidas con pruebas automáticas en `tests/test_robustez.py` (se ejecutan con `pytest`).
