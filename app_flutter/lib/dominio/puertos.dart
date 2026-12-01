// Puertos de salida de la app: lo que la app NECESITA, sin decir cómo se hace.
// Las pantallas y la sesión dependen de estas interfaces; la carpeta datos/ las implementa con HTTP.
// Si mañana el backend cambia (o se usa un mock para pruebas), solo cambia datos/.

import 'modelos.dart';
import 'modelos_admin.dart';

abstract class RepositorioAuth {
  set token(String? valor);
  Future<(String, Usuario)> iniciarSesion(String correo, String contrasena, {String? captcha});
  Future<ConfigCaptcha> configCaptcha();
  Future<(String, Usuario)> registrarse(DatosRegistro datos);
  Future<Usuario> perfil();
  Future<Usuario> actualizarPerfil({required String nombre, required String telefono, String? universidad});
}

abstract class RepositorioInmuebles {
  /// Búsqueda paginada: [desde] = cuántos resultados saltar.
  Future<Pagina<Inmueble>> buscar(Filtros filtros, {int desde = 0});
  Future<Inmueble> detalle(int id);
  Future<List<Inmueble>> mios();
  Future<Inmueble> publicar(NuevoInmueble datos);
  Future<Inmueble> cambiarDisponibilidad(int id, bool disponible);
  Future<void> eliminar(int id);
  Future<String> subirFoto(List<int> bytes, String nombreArchivo);
}

abstract class RepositorioSolicitudes {
  Future<Solicitud> crear(int inmuebleId);
  Future<List<Solicitud>> mias();
  Future<List<Solicitud>> recibidas();
  Future<Solicitud> cancelar(int id);
  Future<Reserva> aprobar(int id, DateTime fechaInicio);
  Future<Solicitud> rechazar(int id);
  Future<ReservaConPago> reservaPorSolicitud(int idSolicitud);
  Future<String> iniciarPago(int idReserva);
  Future<void> cancelarReserva(int idReserva);
}

/// Operaciones del administrador (/admin/...).
abstract class RepositorioAdmin {
  Future<Estadisticas> estadisticas();
  Future<Pagina<UsuarioAdmin>> usuarios({String? rol, String? texto, int desde = 0});
  Future<void> eliminarUsuario(int id);
  Future<Usuario> crearAdministrador({
    required String nombre,
    required String correo,
    required String contrasena,
    required String telefono,
  });
  Future<Pagina<InmuebleAdmin>> inmuebles({String? estado, String? texto, int desde = 0});
  Future<void> suspenderInmueble(int id, bool suspendido);
  Future<void> eliminarInmueble(int id);
  Future<Pagina<SolicitudAdmin>> solicitudes({String? estado, int desde = 0});
  Future<Pagina<ReservaAdmin>> reservas({String? estado, int desde = 0});
  Future<Pagina<PagoAdmin>> pagos({String? estado, int desde = 0});
}

/// Asistente con IA (Gemini en el backend, o reglas locales si no hay clave).
abstract class AsistenteIA {
  /// Opción A: frase libre → filtros.
  Future<BusquedaIA> interpretarBusqueda(String texto);

  /// Opción B: datos del inmueble → título y descripción sugeridos.
  Future<DescripcionIA> redactarDescripcion(NuevoInmueble datos, String notas);
}
