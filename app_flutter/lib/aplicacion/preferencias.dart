import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../nucleo/i18n.dart' as i18n;
import '../nucleo/tema.dart' as tema;

/// Tema claro/oscuro e idioma español/inglés, guardados en el teléfono.
class Preferencias extends ChangeNotifier {
  static const _claveTema = 'ua_tema';
  static const _claveIdioma = 'ua_idioma';

  bool oscuro;
  String idioma;

  Preferencias._(this.oscuro, this.idioma) {
    _aplicar();
  }

  /// Se llama antes de runApp: lo guardado o, si no hay nada, lo del sistema operativo.
  static Future<Preferencias> cargar() async {
    final p = await SharedPreferences.getInstance();
    final sistema = PlatformDispatcher.instance;
    final oscuro = p.getString(_claveTema) == null
        ? sistema.platformBrightness.name == 'dark'
        : p.getString(_claveTema) == 'oscuro';
    final idioma = p.getString(_claveIdioma) ?? (sistema.locale.languageCode == 'en' ? 'en' : 'es');
    return Preferencias._(oscuro, idioma);
  }

  void _aplicar() {
    tema.esOscuro = oscuro;
    i18n.idioma = idioma;
  }

  Future<void> cambiarTema(bool nuevoOscuro) async {
    oscuro = nuevoOscuro;
    _aplicar();
    notifyListeners();
    (await SharedPreferences.getInstance()).setString(_claveTema, oscuro ? 'oscuro' : 'claro');
  }

  Future<void> cambiarIdioma(String nuevo) async {
    idioma = nuevo;
    _aplicar();
    notifyListeners();
    (await SharedPreferences.getInstance()).setString(_claveIdioma, idioma);
  }
}
