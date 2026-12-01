import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/dominio/modelos.dart';
import 'package:app_flutter/dominio/modelos_admin.dart';
import 'package:app_flutter/nucleo/formato.dart';
import 'package:app_flutter/nucleo/i18n.dart';
import 'package:app_flutter/nucleo/tema.dart';

void main() {
  test('pesos() agrupa miles con punto', () {
    expect(pesos(850000), '\$850.000');
    expect(pesos(1150000), '\$1.150.000');
    expect(pesos(500), '\$500');
  });

  test('iniciales()', () {
    expect(iniciales('Laura Gómez'), 'LG');
    expect(iniciales('carlos'), 'C');
  });

  test('Filtros.aQuery() solo envía lo que está activo', () {
    final f = Filtros(texto: ' chapinero ', wifi: true, precioMax: 900000);
    expect(f.aQuery(), {'texto': 'chapinero', 'precio_max': '900000', 'wifi': 'true'});
    expect(f.activos, 2);
  });

  test('Inmueble.fromJson lee el JSON del backend', () {
    final i = Inmueble.fromJson({
      'id_inmueble': 1,
      'arrendador_id': 2,
      'titulo': 'Habitación',
      'descripcion': '',
      'precio': 850000,
      'tipo': 'habitacion',
      'disponibilidad': true,
      'estado': 'publicado',
      'fecha_publicacion': '2026-11-01T10:00:00',
      'ubicacion': {'direccion': 'Cra 7', 'barrio': 'Chapinero', 'latitud': null, 'longitud': null},
      'especificaciones': {'habitaciones': 1, 'banos': 1, 'wifi': true},
      'fotografias': [
        {'url': 'http://localhost:8000/media/a.jpg', 'espacio': 'sala'}
      ],
      'requisitos': ['Codeudor'],
    });
    expect(i.barrio, 'Chapinero');
    expect(i.especificaciones.wifi, true);
    expect(i.portada, 'http://localhost:8000/media/a.jpg');
  });

  test('Modelos del admin leen el JSON de /admin', () {
    final e = Estadisticas.fromJson({'usuarios': 4, 'administradores': 1, 'ingresos': 850000});
    expect(e.usuarios, 4);
    expect(e.estudiantes, 0); // campo ausente -> 0
    expect(e.ingresos, 850000);

    final i = InmuebleAdmin.fromJson({
      'id_inmueble': 3, 'titulo': 'Casa', 'precio': 900000, 'tipo': 'casa', 'barrio': 'Galerías',
      'disponibilidad': false, 'estado': 'suspendido', 'fecha_publicacion': '2026-11-01T10:00:00',
      'arrendador_id': 2, 'arrendador_nombre': 'Carlos', 'foto': null,
    });
    expect(i.suspendido, true);
    expect(i.foto, isNull);

    final pago = PagoAdmin.fromJson({
      'id_pago': 1, 'reserva_id': 1, 'monto': 850000, 'pasarela': 'stripe', 'referencia': null,
      'estado': 'aprobado', 'fecha_pago': null, 'inmueble_titulo': 'Casa',
      'estudiante_nombre': 'Laura', 'arrendador_nombre': 'Carlos',
    });
    expect(pago.fechaPago, isNull);
    expect(nombreDeRol('administrador'), 'Administrador');
  });

  test('tr() traduce al inglés, reemplaza variables y deja el español como respaldo', () {
    idioma = 'en';
    expect(tr('Buscar con IA'), 'Search with AI');
    expect(tr('Mostrando {0} de {1}', {'0': 5, '1': 20}), 'Showing 5 of 20');
    expect(tr('Texto que no existe'), 'Texto que no existe');
    expect(tipoInmueble('apartaestudio'), 'Studio');
    expect(fecha(DateTime(2027, 1, 15, 12)), 'Jan 15, 2027');
    idioma = 'es';
    expect(tr('Buscar con IA'), 'Buscar con IA');
    expect(tipoInmueble('apartaestudio'), 'Apartaestudio');
    expect(fecha(DateTime(2027, 1, 15, 12)), '15 ene 2027');
  });

  test('Los colores cambian con el tema y el blanco de los botones no', () {
    esOscuro = false;
    final fondoClaro = C.n0;
    esOscuro = true;
    expect(C.n0, isNot(fondoClaro));
    expect(C.blanco, fondoClaro);
    esOscuro = false;
  });

  test('BusquedaIA.fromJson convierte la respuesta de /ia/busqueda en filtros', () {
    final r = BusquedaIA.fromJson({
      'tipo': 'habitacion', 'precio_min': null, 'precio_max': 900000, 'barrio': 'Chapinero',
      'wifi': true, 'mascotas': null, 'texto': null, 'entendido': true, 'fuente': 'reglas',
    });
    expect(r.entendido, true);
    expect(r.filtros.tipo, 'habitacion');
    expect(r.filtros.precioMax, 900000);
    expect(r.filtros.wifi, true);
    expect(r.filtros.mascotas, false);
    expect(r.filtros.activos, 4);
  });

  test('DatosRegistro envía el token del captcha solo si existe', () {
    const sin = DatosRegistro(nombre: 'A', correo: 'a@b.co', contrasena: 'x', telefono: '1', rol: 'arrendador');
    expect(sin.toJson().containsKey('captcha_token'), false);
    const con = DatosRegistro(
        nombre: 'A', correo: 'a@b.co', contrasena: 'x', telefono: '1', rol: 'arrendador', captchaToken: 'tok');
    expect(con.toJson()['captcha_token'], 'tok');
  });
}
