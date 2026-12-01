import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dominio/errores.dart';
import '../dominio/modelos.dart';
import '../dominio/puertos.dart';

/// Estado de la sesión: quién está conectado y con qué token.
/// Las pantallas la escuchan (ChangeNotifier + Provider) y cambian solas
/// entre login, app del estudiante y app del arrendador.
class Sesion extends ChangeNotifier {
  final RepositorioAuth _auth;
  Sesion(this._auth);

  static const _claveToken = 'ua_token';

  Usuario? usuario;
  bool iniciando = true;
  String? errorInicio;

  bool get conectado => usuario != null;

  /// Al abrir la app: si hay un token guardado, recupera el perfil.
  Future<void> iniciar() async {
    // La primera vez ya está en "iniciando"; solo se notifica en un reintento.
    if (!iniciando || errorInicio != null) {
      iniciando = true;
      errorInicio = null;
      notifyListeners();
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_claveToken);
    if (token != null) {
      _auth.token = token;
      try {
        usuario = await _auth.perfil();
      } on ErrorApi catch (e) {
        if (e.noAutorizado) {
          // Token vencido: se borra y se pide login de nuevo.
          await prefs.remove(_claveToken);
          _auth.token = null;
        } else {
          // Sin conexión: no se borra el token, se ofrece reintentar.
          errorInicio = e.mensaje;
        }
      }
    }
    iniciando = false;
    notifyListeners();
  }

  Future<void> ingresar(String correo, String contrasena, {String? captcha}) async =>
      _guardar(await _auth.iniciarSesion(correo, contrasena, captcha: captcha));

  /// Si el backend exige captcha (si falla la consulta, se asume apagado y el backend decide).
  Future<ConfigCaptcha> configCaptcha() async {
    try {
      return await _auth.configCaptcha();
    } catch (_) {
      return ConfigCaptcha.apagado;
    }
  }

  Future<void> registrarse(DatosRegistro datos) async => _guardar(await _auth.registrarse(datos));

  Future<void> actualizarPerfil({required String nombre, required String telefono, String? universidad}) async {
    usuario = await _auth.actualizarPerfil(nombre: nombre, telefono: telefono, universidad: universidad);
    notifyListeners();
  }

  Future<void> salir() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_claveToken);
    _auth.token = null;
    usuario = null;
    errorInicio = null;
    notifyListeners();
  }

  Future<void> _guardar((String, Usuario) sesion) async {
    final (token, u) = sesion;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveToken, token);
    _auth.token = token;
    usuario = u;
    errorInicio = null;
    notifyListeners();
  }
}
