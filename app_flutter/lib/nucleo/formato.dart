import 'config.dart';
import 'i18n.dart';

/// 850000 -> "$850.000"
String pesos(int valor) {
  final digitos = valor.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digitos.length; i++) {
    if (i > 0 && (digitos.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digitos[i]);
  }
  return '\$${valor < 0 ? '-' : ''}$buffer';
}

const _meses = {
  'es': ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'],
  'en': ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
};

/// DateTime -> "15 ene 2027" (español) o "Jan 15, 2027" (inglés)
String fecha(DateTime f) {
  final l = f.toLocal();
  final mes = _meses[idioma]![l.month - 1];
  return idioma == 'en' ? '$mes ${l.day}, ${l.year}' : '${l.day} $mes ${l.year}';
}

/// Las fotos subidas al backend llegan como http://localhost:8000/media/...
/// El emulador no ve "localhost" como tu PC, así que se cambia por la URL configurada.
String urlImagen(String url) {
  final api = Uri.parse(Config.urlApi);
  return url.replaceFirst(
    RegExp(r'^https?://(localhost|127\.0\.0\.1)(:\d+)?'),
    '${api.scheme}://${api.host}:${api.port}',
  );
}

/// "Laura Gómez" -> "LG"
String iniciales(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return '?';
  final segunda = partes.length > 1 ? partes[1][0] : '';
  return (partes.first[0] + segunda).toUpperCase();
}

/// Nombres visibles de los tipos de inmueble del backend.
const Map<String, String> tiposInmueble = {
  'habitacion': 'Habitación',
  'apartamento': 'Apartamento',
  'apartaestudio': 'Apartaestudio',
  'casa': 'Casa',
};

/// Nombre del tipo de inmueble en el idioma actual.
String tipoInmueble(String clave) => tr(tiposInmueble[clave] ?? clave);
