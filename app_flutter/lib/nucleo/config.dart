/// Configuración de la app.
///
/// `10.0.2.2` es la dirección con la que el emulador de Android ve tu PC.
/// Para un celular real, ejecuta con la IP de tu PC en la red wifi:
///   flutter run --dart-define=API_URL=http://192.168.1.10:8000
class Config {
  static const String urlApi =
      String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000');
}
