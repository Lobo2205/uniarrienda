// Traducción español → inglés. Las claves son el mismo texto en español, así el código se sigue
// leyendo en español y si falta una traducción se muestra el texto original (nunca queda vacío).
import 'traducciones_en.dart';

/// Idioma actual: 'es' o 'en'. Lo cambia [Preferencias]; al cambiarlo la app se vuelve a dibujar.
String idioma = 'es';

/// tr('Hola {nombre}', {'nombre': 'Ana'}) → "Hola Ana" o "Hello Ana".
String tr(String texto, [Map<String, Object?>? vars]) {
  var s = idioma == 'en' ? (traduccionesEn[texto] ?? texto) : texto;
  vars?.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}
