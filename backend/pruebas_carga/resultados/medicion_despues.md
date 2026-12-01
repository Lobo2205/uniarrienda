# Medición «despues» · 2026-11-27T21:34:41

15 peticiones por endpoint, una tras otra.

| Endpoint | Mediana (ms) | p95 (ms) | Filas | Tamaño (KB) | Consultas SQL |
| --- | ---: | ---: | ---: | ---: | ---: |
| Búsqueda sin filtros (estudiante) | 10.8 | 16.4 | 50 | 37.9 | 4 |
| Búsqueda con filtros | 10.4 | 11.1 | 50 | 39.3 | 4 |
| Búsqueda por texto | 13.1 | 16.1 | 50 | 39.4 | 4 |
| Mis inmuebles (arrendador con 60) | 12.1 | 12.9 | 68 | 53.5 | 4 |
| Solicitudes recibidas (arrendador grande) | 22.3 | 30.4 | 293 | 108.3 | 7 |
| Mis solicitudes (estudiante con 60) | 15.7 | 17.5 | 58 | 21.4 | 7 |
| Admin · estadísticas | 9.0 | 12.9 | 1 | 0.3 | 14 |
| Admin · usuarios | 6.2 | 8.6 | 100 | 20.4 | 3 |
| Admin · inmuebles | 14.1 | 15.8 | 100 | 32.2 | 3 |
| Admin · solicitudes | 8.5 | 9.8 | 100 | 26.4 | 3 |
| Admin · reservas | 8.3 | 8.9 | 100 | 27.1 | 3 |
| Admin · pagos | 9.0 | 10.0 | 100 | 27.0 | 3 |
