import '../dominio/modelos.dart';
import '../dominio/puertos.dart';
import 'cliente_api.dart';

/// Adaptador HTTP de [RepositorioInmuebles]: /inmuebles y /fotos.
class ApiInmuebles implements RepositorioInmuebles {
  final ClienteApi api;
  ApiInmuebles(this.api);

  Inmueble _uno(dynamic j) => Inmueble.fromJson((j as Map).cast<String, dynamic>());
  List<Inmueble> _lista(dynamic j) => (j as List).map(_uno).toList();

  /// Resultados por página (el backend permite hasta 100).
  static const porPagina = 20;

  @override
  Future<Pagina<Inmueble>> buscar(Filtros filtros, {int desde = 0}) async {
    final (datos, total) = await api.getPagina('/inmuebles',
        {...filtros.aQuery(), 'limite': '$porPagina', 'desplazamiento': '$desde'});
    return Pagina(datos.map(_uno).toList(), total);
  }

  @override
  Future<Inmueble> detalle(int id) async => _uno(await api.get('/inmuebles/$id'));

  @override
  Future<List<Inmueble>> mios() async => _lista(await api.get('/inmuebles/mios'));

  @override
  Future<Inmueble> publicar(NuevoInmueble datos) async => _uno(await api.post('/inmuebles', datos.toJson()));

  @override
  Future<Inmueble> cambiarDisponibilidad(int id, bool disponible) async =>
      _uno(await api.patch('/inmuebles/$id/disponibilidad', {'disponible': disponible}));

  @override
  Future<void> eliminar(int id) async {
    await api.delete('/inmuebles/$id');
  }

  @override
  Future<String> subirFoto(List<int> bytes, String nombreArchivo) async =>
      (await api.subirImagen('/fotos', bytes, nombreArchivo))['url'] as String;
}
