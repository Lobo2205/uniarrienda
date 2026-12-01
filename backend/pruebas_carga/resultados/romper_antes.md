# Pruebas para romper la app «antes» · 2026-11-27T21:29:11



| Categoría | Escenario | Esperado | Obtenido | Resultado |
| --- | --- | --- | --- | --- |
| Datos inválidos | Barrio de 300 caracteres (la columna admite 120) | 422 | 500 | FALLA |
| Datos inválidos | Dirección de 500 caracteres (la columna admite 200) | 422 | 500 | FALLA |
| Datos inválidos | URL de foto de 1000 caracteres (admite 500) | 422 | 500 | FALLA |
| Datos inválidos | Espacio de foto de 200 caracteres (admite 60) | 422 | 500 | FALLA |
| Datos inválidos | Requisito de 1000 caracteres (admite 300) | 422 | 500 | FALLA |
| Datos inválidos | Descripción de 2 MB | 422 | 201 | FALLA |
| Datos inválidos | 500 fotos en un inmueble | 422 | 201 | FALLA |
| Datos inválidos | 1000 requisitos en un inmueble | 422 | 201 | FALLA |
| Datos inválidos | Latitud 200 (fuera del planeta) | 422 | 201 | FALLA |
| Datos inválidos | Precio negativo | 422 | 422 | OK |
| Datos inválidos | Precio absurdo (10 billones) | 422 | 500 | FALLA |
| Datos inválidos | Tipo de inmueble inventado | 422 | 422 | OK |
| Datos inválidos | Registro con universidad de 500 caracteres (admite 160) | 422 | 500 | FALLA |
| Datos inválidos | Perfil con nombre de 500 caracteres | 422 | 500 | FALLA |
| Datos inválidos | Búsqueda con texto de 10.000 caracteres | 200 o 422 | 200 | OK |
| Datos inválidos | Búsqueda con comodines SQL (%_') | 200 | 200 | OK |
| Datos inválidos | JSON mal formado | 422 | 422 | OK |
| Seguridad | Token falso | 401 | 401 | OK |
| Seguridad | Sin token en una ruta privada | 401 | 401 | OK |
| Seguridad | Estudiante entrando a rutas de administrador | 403 | 403 | OK |
| Seguridad | Arrendador cambiando el inmueble de otro | 403 | 403 | OK |
| Seguridad | Inmueble que no existe | 404 | 404 | OK |
| Seguridad | ID negativo | 404 o 422 | 404 | OK |
| Concurrencia | 10 registros simultáneos con el mismo correo | 1×201 y 9×409 | [201, 500, 500, 500, 500, 500, 500, 500, 500, 500] | FALLA |
| Concurrencia | 10 solicitudes simultáneas del mismo estudiante al mismo inmueble | 1×201 y 9×409 | [201, 201, 409, 409, 409, 409, 409, 409, 409, 409] | FALLA |
| Concurrencia | Aprobar 5 veces a la vez la misma solicitud | 1×201 y el resto 400/409 | [201, 500, 500, 500, 500] | FALLA |
| Reglas de negocio | Aprobar una segunda solicitud del mismo inmueble (doble reserva) | 400 o 409 | 201 | FALLA |
| Reglas de negocio | Cancelar una reserva ya pagada | 400 | 400 | OK |
| Reglas de negocio | Iniciar otra vez un pago ya aprobado | 400 | 400 | OK |
| Reglas de negocio | Solicitar el propio inmueble (arrendador) | 403 | 403 | OK |
| Volumen | Búsqueda sin filtros devuelve una página, no toda la base | ≤ 100 filas | 541 | FALLA |
| Volumen | Pedir 100.000 resultados de una vez | 422 | 200 | FALLA |
| Volumen | Página negativa | 422 | 200 | FALLA |
