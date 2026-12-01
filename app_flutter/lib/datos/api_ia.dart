import '../dominio/modelos.dart';
import '../dominio/puertos.dart';
import 'cliente_api.dart';

/// Adaptador HTTP del asistente: /ia/busqueda y /ia/descripcion.
class ApiIA implements AsistenteIA {
  final ClienteApi api;
  ApiIA(this.api);

  @override
  Future<BusquedaIA> interpretarBusqueda(String texto) async =>
      BusquedaIA.fromJson(await api.post('/ia/busqueda', {'texto': texto.trim()}) as Map<String, dynamic>);

  @override
  Future<DescripcionIA> redactarDescripcion(NuevoInmueble d, String notas) async {
    final j = await api.post('/ia/descripcion', {
      'tipo': d.tipo,
      'barrio': d.barrio.trim(),
      'precio': d.precio,
      'especificaciones': d.especificaciones.toJson(),
      'requisitos': d.requisitos,
      'notas': notas.trim(),
    });
    return DescripcionIA.fromJson(j as Map<String, dynamic>);
  }
}
