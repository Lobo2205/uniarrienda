# Medición «antes» · 2026-11-27T21:28:38

15 peticiones por endpoint, una tras otra.

| Endpoint | Mediana (ms) | p95 (ms) | Filas | Tamaño (KB) | Consultas SQL |
| --- | ---: | ---: | ---: | ---: | ---: |
| Búsqueda sin filtros (estudiante) | 61.3 | 89.9 | 526 | 410.3 | 5 |
| Búsqueda con filtros | 20.5 | 25.2 | 167 | 131.1 | 3 |
| Búsqueda por texto | 13.2 | 14.8 | 69 | 54.4 | 3 |
| Mis inmuebles (arrendador con 60) | 12.1 | 14.5 | 68 | 53.5 | 4 |
| Solicitudes recibidas (arrendador grande) | 707.1 | 766.0 | 288 | 106.4 | 1442 |
| Mis solicitudes (estudiante con 60) | 145.9 | 162.8 | 58 | 21.4 | 292 |
| Admin · estadísticas | 8.4 | 9.6 | 1 | 0.3 | 14 |
| Admin · usuarios | 15.2 | 20.1 | 504 | 102.7 | 2 |
| Admin · inmuebles | 51.2 | 57.6 | 606 | 195.3 | 2 |
| Admin · solicitudes | 14.7 | 17.6 | 694 | 182.2 | 2 |
| Admin · reservas | 7.7 | 8.4 | 100 | 27.1 | 2 |
| Admin · pagos | 8.0 | 8.8 | 100 | 27.1 | 2 |
