import '../dominio/modelos.dart';
import '../dominio/puertos.dart';
import 'cliente_api.dart';

/// Adaptador HTTP de [RepositorioSolicitudes]: /solicitudes, /reservas y el inicio del pago.
class ApiSolicitudes implements RepositorioSolicitudes {
  final ClienteApi api;
  ApiSolicitudes(this.api);

  Solicitud _sol(dynamic j) => Solicitud.fromJson((j as Map).cast<String, dynamic>());

  @override
  Future<Solicitud> crear(int inmuebleId) async => _sol(await api.post('/solicitudes', {'inmueble_id': inmuebleId}));

  @override
  Future<List<Solicitud>> mias() async => (await api.get('/solicitudes/mias') as List).map(_sol).toList();

  @override
  Future<List<Solicitud>> recibidas() async => (await api.get('/solicitudes/recibidas') as List).map(_sol).toList();

  @override
  Future<Solicitud> cancelar(int id) async => _sol(await api.post('/solicitudes/$id/cancelar'));

  @override
  Future<Reserva> aprobar(int id, DateTime fechaInicio) async {
    final j = await api.post('/solicitudes/$id/aprobar', {'fecha_inicio': fechaInicio.toIso8601String()});
    return Reserva.fromJson((j as Map).cast<String, dynamic>());
  }

  @override
  Future<Solicitud> rechazar(int id) async => _sol(await api.post('/solicitudes/$id/rechazar'));

  @override
  Future<ReservaConPago> reservaPorSolicitud(int idSolicitud) async =>
      ReservaConPago.fromJson((await api.get('/reservas/por-solicitud/$idSolicitud') as Map).cast<String, dynamic>());

  @override
  Future<String> iniciarPago(int idReserva) async =>
      (await api.post('/reservas/$idReserva/iniciar-pago'))['url_pago'] as String;

  @override
  Future<void> cancelarReserva(int idReserva) async {
    await api.post('/reservas/$idReserva/cancelar');
  }
}
