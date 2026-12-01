// Modelos de lectura del administrador. Son "filas" que el backend ya arma con
// datos de varias tablas (por ejemplo, una reserva con el nombre del estudiante
// y el título del inmueble), por eso no son las mismas entidades de modelos.dart.

DateTime _fecha(dynamic v) => DateTime.tryParse(v?.toString() ?? '') ?? DateTime.now();
Map<String, dynamic> _mapa(dynamic j) => (j as Map).cast<String, dynamic>();

class Estadisticas {
  final int usuarios;
  final int estudiantes;
  final int arrendadores;
  final int administradores;
  final int inmuebles;
  final int inmueblesDisponibles;
  final int inmueblesSuspendidos;
  final int solicitudes;
  final int solicitudesPendientes;
  final int reservas;
  final int reservasConfirmadas;
  final int pagosAprobados;
  final int ingresos;

  const Estadisticas({
    required this.usuarios,
    required this.estudiantes,
    required this.arrendadores,
    required this.administradores,
    required this.inmuebles,
    required this.inmueblesDisponibles,
    required this.inmueblesSuspendidos,
    required this.solicitudes,
    required this.solicitudesPendientes,
    required this.reservas,
    required this.reservasConfirmadas,
    required this.pagosAprobados,
    required this.ingresos,
  });

  factory Estadisticas.fromJson(dynamic json) {
    final j = _mapa(json);
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return Estadisticas(
      usuarios: n('usuarios'),
      estudiantes: n('estudiantes'),
      arrendadores: n('arrendadores'),
      administradores: n('administradores'),
      inmuebles: n('inmuebles'),
      inmueblesDisponibles: n('inmuebles_disponibles'),
      inmueblesSuspendidos: n('inmuebles_suspendidos'),
      solicitudes: n('solicitudes'),
      solicitudesPendientes: n('solicitudes_pendientes'),
      reservas: n('reservas'),
      reservasConfirmadas: n('reservas_confirmadas'),
      pagosAprobados: n('pagos_aprobados'),
      ingresos: n('ingresos'),
    );
  }
}

class UsuarioAdmin {
  final int id;
  final String nombre;
  final String correo;
  final String telefono;
  final String rol;
  final String? universidad;
  final int inmuebles;
  final int solicitudes;

  const UsuarioAdmin({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.telefono,
    required this.rol,
    this.universidad,
    required this.inmuebles,
    required this.solicitudes,
  });

  factory UsuarioAdmin.fromJson(dynamic json) {
    final j = _mapa(json);
    return UsuarioAdmin(
      id: j['id_usuario'] as int,
      nombre: j['nombre'] as String,
      correo: j['correo'] as String,
      telefono: j['telefono'] as String? ?? '',
      rol: j['rol'] as String,
      universidad: j['universidad'] as String?,
      inmuebles: j['inmuebles'] as int? ?? 0,
      solicitudes: j['solicitudes'] as int? ?? 0,
    );
  }
}

class InmuebleAdmin {
  final int id;
  final String titulo;
  final int precio;
  final String tipo;
  final String barrio;
  final bool disponible;
  final String estado; // publicado | suspendido
  final DateTime fechaPublicacion;
  final int arrendadorId;
  final String arrendadorNombre;
  final String? foto;

  const InmuebleAdmin({
    required this.id,
    required this.titulo,
    required this.precio,
    required this.tipo,
    required this.barrio,
    required this.disponible,
    required this.estado,
    required this.fechaPublicacion,
    required this.arrendadorId,
    required this.arrendadorNombre,
    this.foto,
  });

  bool get suspendido => estado == 'suspendido';

  factory InmuebleAdmin.fromJson(dynamic json) {
    final j = _mapa(json);
    return InmuebleAdmin(
      id: j['id_inmueble'] as int,
      titulo: j['titulo'] as String,
      precio: j['precio'] as int,
      tipo: j['tipo'] as String,
      barrio: j['barrio'] as String? ?? '',
      disponible: j['disponibilidad'] as bool? ?? false,
      estado: j['estado'] as String? ?? 'publicado',
      fechaPublicacion: _fecha(j['fecha_publicacion']),
      arrendadorId: j['arrendador_id'] as int,
      arrendadorNombre: j['arrendador_nombre'] as String? ?? '',
      foto: j['foto'] as String?,
    );
  }
}

class SolicitudAdmin {
  final int id;
  final String estado;
  final DateTime fecha;
  final int inmuebleId;
  final String inmuebleTitulo;
  final String estudianteNombre;
  final String arrendadorNombre;

  const SolicitudAdmin({
    required this.id,
    required this.estado,
    required this.fecha,
    required this.inmuebleId,
    required this.inmuebleTitulo,
    required this.estudianteNombre,
    required this.arrendadorNombre,
  });

  factory SolicitudAdmin.fromJson(dynamic json) {
    final j = _mapa(json);
    return SolicitudAdmin(
      id: j['id_solicitud'] as int,
      estado: j['estado'] as String,
      fecha: _fecha(j['fecha_solicitud']),
      inmuebleId: j['inmueble_id'] as int,
      inmuebleTitulo: j['inmueble_titulo'] as String? ?? '',
      estudianteNombre: j['estudiante_nombre'] as String? ?? '',
      arrendadorNombre: j['arrendador_nombre'] as String? ?? '',
    );
  }
}

class ReservaAdmin {
  final int id;
  final String estado;
  final DateTime fechaInicio;
  final int monto;
  final String inmuebleTitulo;
  final String estudianteNombre;
  final String arrendadorNombre;
  final String? pagoEstado;

  const ReservaAdmin({
    required this.id,
    required this.estado,
    required this.fechaInicio,
    required this.monto,
    required this.inmuebleTitulo,
    required this.estudianteNombre,
    required this.arrendadorNombre,
    this.pagoEstado,
  });

  factory ReservaAdmin.fromJson(dynamic json) {
    final j = _mapa(json);
    return ReservaAdmin(
      id: j['id_reserva'] as int,
      estado: j['estado'] as String,
      fechaInicio: _fecha(j['fecha_inicio']),
      monto: j['monto'] as int,
      inmuebleTitulo: j['inmueble_titulo'] as String? ?? '',
      estudianteNombre: j['estudiante_nombre'] as String? ?? '',
      arrendadorNombre: j['arrendador_nombre'] as String? ?? '',
      pagoEstado: j['pago_estado'] as String?,
    );
  }
}

class PagoAdmin {
  final int id;
  final int reservaId;
  final int monto;
  final String pasarela;
  final String? referencia;
  final String estado;
  final DateTime? fechaPago;
  final String inmuebleTitulo;
  final String estudianteNombre;
  final String arrendadorNombre;

  const PagoAdmin({
    required this.id,
    required this.reservaId,
    required this.monto,
    required this.pasarela,
    this.referencia,
    required this.estado,
    this.fechaPago,
    required this.inmuebleTitulo,
    required this.estudianteNombre,
    required this.arrendadorNombre,
  });

  factory PagoAdmin.fromJson(dynamic json) {
    final j = _mapa(json);
    return PagoAdmin(
      id: j['id_pago'] as int,
      reservaId: j['reserva_id'] as int,
      monto: j['monto'] as int,
      pasarela: j['pasarela'] as String? ?? '',
      referencia: j['referencia'] as String?,
      estado: j['estado'] as String,
      fechaPago: j['fecha_pago'] == null ? null : _fecha(j['fecha_pago']),
      inmuebleTitulo: j['inmueble_titulo'] as String? ?? '',
      estudianteNombre: j['estudiante_nombre'] as String? ?? '',
      arrendadorNombre: j['arrendador_nombre'] as String? ?? '',
    );
  }
}
