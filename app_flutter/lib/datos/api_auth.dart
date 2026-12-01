import '../dominio/modelos.dart';
import '../dominio/puertos.dart';
import 'cliente_api.dart';

/// Adaptador HTTP de [RepositorioAuth]: /auth/* y /usuarios/yo.
class ApiAuth implements RepositorioAuth {
  final ClienteApi api;
  ApiAuth(this.api);

  @override
  set token(String? valor) => api.token = valor;

  (String, Usuario) _sesion(dynamic j) =>
      (j['token'] as String, Usuario.fromJson((j['usuario'] as Map).cast<String, dynamic>()));

  @override
  Future<(String, Usuario)> iniciarSesion(String correo, String contrasena, {String? captcha}) async =>
      _sesion(await api.post('/auth/login', {
        'correo': correo,
        'contrasena': contrasena,
        if (captcha != null) 'captcha_token': captcha,
      }));

  @override
  Future<ConfigCaptcha> configCaptcha() async {
    final j = await api.get('/captcha/config') as Map;
    return ConfigCaptcha(j['activo'] == true, j['clave_sitio'] as String?);
  }

  @override
  Future<(String, Usuario)> registrarse(DatosRegistro datos) async =>
      _sesion(await api.post('/auth/registro', datos.toJson()));

  @override
  Future<Usuario> perfil() async => Usuario.fromJson((await api.get('/usuarios/yo') as Map).cast<String, dynamic>());

  @override
  Future<Usuario> actualizarPerfil({required String nombre, required String telefono, String? universidad}) async {
    final j = await api.put('/usuarios/yo', {'nombre': nombre, 'telefono': telefono, 'universidad': universidad});
    return Usuario.fromJson((j as Map).cast<String, dynamic>());
  }
}
