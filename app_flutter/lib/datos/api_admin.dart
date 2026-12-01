import '../dominio/modelos.dart';
import '../dominio/modelos_admin.dart';
import '../dominio/puertos.dart';
import 'cliente_api.dart';

/// Adaptador HTTP de [RepositorioAdmin]: endpoints /admin/... del backend.
class ApiAdmin implements RepositorioAdmin {
  final ClienteApi api;
  ApiAdmin(this.api);

  /// Solo agrega a la consulta los filtros que tienen valor.
  Map<String, String> _query(Map<String, String?> valores) => {
        for (final e in valores.entries)
          if (e.value != null && e.value!.trim().isNotEmpty) e.key: e.value!.trim(),
      };

  static const porPagina = 50;

  /// Pide una página de una lista del admin y convierte cada fila.
  Future<Pagina<T>> _pagina<T>(String ruta, Map<String, String?> filtros, int desde, T Function(dynamic) convertir) async {
    final (datos, total) = await api.getPagina(ruta, {
      ..._query(filtros),
      'limite': '$porPagina',
      'desplazamiento': '$desde',
    });
    return Pagina(datos.map(convertir).toList(), total);
  }

  @override
  Future<Estadisticas> estadisticas() async => Estadisticas.fromJson(await api.get('/admin/estadisticas'));

  @override
  Future<Pagina<UsuarioAdmin>> usuarios({String? rol, String? texto, int desde = 0}) =>
      _pagina('/admin/usuarios', {'rol': rol, 'texto': texto}, desde, UsuarioAdmin.fromJson);

  @override
  Future<void> eliminarUsuario(int id) async {
    await api.delete('/admin/usuarios/$id');
  }

  @override
  Future<Usuario> crearAdministrador({
    required String nombre,
    required String correo,
    required String contrasena,
    required String telefono,
  }) async {
    final j = await api.post('/admin/administradores', {
      'nombre': nombre.trim(),
      'correo': correo.trim(),
      'contrasena': contrasena,
      'telefono': telefono.trim(),
    });
    return Usuario.fromJson((j as Map).cast<String, dynamic>());
  }

  @override
  Future<Pagina<InmuebleAdmin>> inmuebles({String? estado, String? texto, int desde = 0}) =>
      _pagina('/admin/inmuebles', {'estado': estado, 'texto': texto}, desde, InmuebleAdmin.fromJson);

  @override
  Future<void> suspenderInmueble(int id, bool suspendido) async {
    await api.patch('/admin/inmuebles/$id/suspension', {'suspendido': suspendido});
  }

  @override
  Future<void> eliminarInmueble(int id) async {
    await api.delete('/admin/inmuebles/$id');
  }

  @override
  Future<Pagina<SolicitudAdmin>> solicitudes({String? estado, int desde = 0}) =>
      _pagina('/admin/solicitudes', {'estado': estado}, desde, SolicitudAdmin.fromJson);

  @override
  Future<Pagina<ReservaAdmin>> reservas({String? estado, int desde = 0}) =>
      _pagina('/admin/reservas', {'estado': estado}, desde, ReservaAdmin.fromJson);

  @override
  Future<Pagina<PagoAdmin>> pagos({String? estado, int desde = 0}) =>
      _pagina('/admin/pagos', {'estado': estado}, desde, PagoAdmin.fromJson);
}
