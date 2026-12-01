// Entidades de la app. Reflejan el modelo de dominio V7 que expone el backend.
// Cada clase sabe construirse desde el JSON (fromJson) y, si se envía, convertirse en JSON.

import '../nucleo/i18n.dart';

DateTime _fecha(dynamic v) => DateTime.tryParse(v?.toString() ?? '') ?? DateTime.now();

/// 'arrendador' -> 'Arrendador'
String nombreDeRol(String rol) => switch (rol) {
      'estudiante' => tr('Estudiante'),
      'arrendador' => tr('Arrendador'),
      'administrador' => tr('Administrador'),
      _ => rol,
    };

class Usuario {
  final int id;
  final String nombre;
  final String correo;
  final String telefono;
  final String rol; // 'estudiante' | 'arrendador'
  final String? universidad;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.telefono,
    required this.rol,
    this.universidad,
  });

  bool get esArrendador => rol == 'arrendador';
  bool get esEstudiante => rol == 'estudiante';
  bool get esAdministrador => rol == 'administrador';

  String get nombreRol => nombreDeRol(rol);

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: j['id_usuario'] as int,
        nombre: j['nombre'] as String,
        correo: j['correo'] as String,
        telefono: j['telefono'] as String? ?? '',
        rol: j['rol'] as String,
        universidad: j['universidad'] as String?,
      );
}

class Especificaciones {
  int habitaciones;
  int banos;
  bool cocina;
  bool estacionamiento;
  bool mascotas;
  bool wifi;
  bool serviciosIncluidos;

  Especificaciones({
    this.habitaciones = 1,
    this.banos = 1,
    this.cocina = false,
    this.estacionamiento = false,
    this.mascotas = false,
    this.wifi = false,
    this.serviciosIncluidos = false,
  });

  factory Especificaciones.fromJson(Map<String, dynamic> j) => Especificaciones(
        habitaciones: j['habitaciones'] as int? ?? 1,
        banos: j['banos'] as int? ?? 1,
        cocina: j['cocina'] as bool? ?? false,
        estacionamiento: j['estacionamiento'] as bool? ?? false,
        mascotas: j['mascotas'] as bool? ?? false,
        wifi: j['wifi'] as bool? ?? false,
        serviciosIncluidos: j['servicios_incluidos'] as bool? ?? false,
      );

  Map<String, dynamic> toJson() => {
        'habitaciones': habitaciones,
        'banos': banos,
        'cocina': cocina,
        'estacionamiento': estacionamiento,
        'mascotas': mascotas,
        'wifi': wifi,
        'servicios_incluidos': serviciosIncluidos,
      };
}

class Foto {
  final String url;
  final String espacio;
  const Foto(this.url, [this.espacio = 'general']);

  factory Foto.fromJson(Map<String, dynamic> j) => Foto(j['url'] as String, j['espacio'] as String? ?? 'general');
  Map<String, dynamic> toJson() => {'url': url, 'espacio': espacio};
}

/// Perfil público del arrendador que se muestra en el detalle del inmueble.
class Anfitrion {
  final int id;
  final String nombre;
  final String telefono;
  const Anfitrion(this.id, this.nombre, this.telefono);

  factory Anfitrion.fromJson(Map<String, dynamic> j) =>
      Anfitrion(j['id_usuario'] as int, j['nombre'] as String, j['telefono'] as String? ?? '');
}

class Inmueble {
  final int id;
  final int arrendadorId;
  final String titulo;
  final String descripcion;
  final int precio;
  final String tipo;
  final bool disponible;
  final String estado;
  final DateTime fechaPublicacion;
  final String direccion;
  final String barrio;
  final double? latitud;
  final double? longitud;
  final Especificaciones especificaciones;
  final List<Foto> fotos;
  final List<String> requisitos;
  final Anfitrion? anfitrion;

  const Inmueble({
    required this.id,
    required this.arrendadorId,
    required this.titulo,
    required this.descripcion,
    required this.precio,
    required this.tipo,
    required this.disponible,
    required this.estado,
    required this.fechaPublicacion,
    required this.direccion,
    required this.barrio,
    this.latitud,
    this.longitud,
    required this.especificaciones,
    required this.fotos,
    required this.requisitos,
    this.anfitrion,
  });

  String? get portada => fotos.isEmpty ? null : fotos.first.url;

  factory Inmueble.fromJson(Map<String, dynamic> j) {
    final u = (j['ubicacion'] as Map?)?.cast<String, dynamic>() ?? const {};
    return Inmueble(
      id: j['id_inmueble'] as int,
      arrendadorId: j['arrendador_id'] as int,
      titulo: j['titulo'] as String,
      descripcion: j['descripcion'] as String? ?? '',
      precio: j['precio'] as int,
      tipo: j['tipo'] as String,
      disponible: j['disponibilidad'] as bool? ?? true,
      estado: j['estado'] as String? ?? 'publicado',
      fechaPublicacion: _fecha(j['fecha_publicacion']),
      direccion: u['direccion'] as String? ?? '',
      barrio: u['barrio'] as String? ?? '',
      latitud: (u['latitud'] as num?)?.toDouble(),
      longitud: (u['longitud'] as num?)?.toDouble(),
      especificaciones: Especificaciones.fromJson((j['especificaciones'] as Map?)?.cast<String, dynamic>() ?? {}),
      fotos: ((j['fotografias'] as List?) ?? []).map((f) => Foto.fromJson((f as Map).cast<String, dynamic>())).toList(),
      requisitos: ((j['requisitos'] as List?) ?? []).map((r) => r.toString()).toList(),
      anfitrion: j['arrendador'] == null ? null : Anfitrion.fromJson((j['arrendador'] as Map).cast<String, dynamic>()),
    );
  }
}

class Solicitud {
  final int id;
  final int estudianteId;
  final int inmuebleId;
  final String estado; // pendiente | aprobada | rechazada | cancelada
  final DateTime fecha;
  final String? inmuebleTitulo;
  final int? inmueblePrecio;
  final String? inmuebleFoto;
  final String? estudianteNombre;
  final String? estudianteUniversidad;
  final int? idReserva;

  const Solicitud({
    required this.id,
    required this.estudianteId,
    required this.inmuebleId,
    required this.estado,
    required this.fecha,
    this.inmuebleTitulo,
    this.inmueblePrecio,
    this.inmuebleFoto,
    this.estudianteNombre,
    this.estudianteUniversidad,
    this.idReserva,
  });

  bool get pendiente => estado == 'pendiente';
  bool get aprobada => estado == 'aprobada';

  factory Solicitud.fromJson(Map<String, dynamic> j) => Solicitud(
        id: j['id_solicitud'] as int,
        estudianteId: j['estudiante_id'] as int,
        inmuebleId: j['inmueble_id'] as int,
        estado: j['estado'] as String,
        fecha: _fecha(j['fecha_solicitud']),
        inmuebleTitulo: j['inmueble_titulo'] as String?,
        inmueblePrecio: j['inmueble_precio'] as int?,
        inmuebleFoto: j['inmueble_foto'] as String?,
        estudianteNombre: j['estudiante_nombre'] as String?,
        estudianteUniversidad: j['estudiante_universidad'] as String?,
        idReserva: j['id_reserva'] as int?,
      );
}

class Reserva {
  final int id;
  final int solicitudId;
  final int inmuebleId;
  final int estudianteId;
  final int arrendadorId;
  final DateTime fechaInicio;
  final int monto;
  final String estado; // activa | cancelada | confirmada
  final DateTime fechaCreacion;

  const Reserva({
    required this.id,
    required this.solicitudId,
    required this.inmuebleId,
    required this.estudianteId,
    required this.arrendadorId,
    required this.fechaInicio,
    required this.monto,
    required this.estado,
    required this.fechaCreacion,
  });

  factory Reserva.fromJson(Map<String, dynamic> j) => Reserva(
        id: j['id_reserva'] as int,
        solicitudId: j['solicitud_id'] as int,
        inmuebleId: j['inmueble_id'] as int,
        estudianteId: j['estudiante_id'] as int,
        arrendadorId: j['arrendador_id'] as int,
        fechaInicio: _fecha(j['fecha_inicio']),
        monto: j['monto'] as int,
        estado: j['estado'] as String,
        fechaCreacion: _fecha(j['fecha_creacion']),
      );
}

class Pago {
  final int id;
  final int monto;
  final String pasarela;
  final String? referencia;
  final String estado; // sin_iniciar | pendiente | confirmando | aprobado | rechazado
  final DateTime? fechaPago;

  const Pago({
    required this.id,
    required this.monto,
    required this.pasarela,
    this.referencia,
    required this.estado,
    this.fechaPago,
  });

  factory Pago.fromJson(Map<String, dynamic> j) => Pago(
        id: j['id_pago'] as int,
        monto: j['monto'] as int,
        pasarela: j['pasarela'] as String? ?? '',
        referencia: j['referencia'] as String?,
        estado: j['estado'] as String,
        fechaPago: j['fecha_pago'] == null ? null : _fecha(j['fecha_pago']),
      );
}

class ReservaConPago {
  final Reserva reserva;
  final Pago pago;
  final String? urlPago; // solo llega cuando el pago está pendiente

  const ReservaConPago(this.reserva, this.pago, this.urlPago);

  factory ReservaConPago.fromJson(Map<String, dynamic> j) => ReservaConPago(
        Reserva.fromJson((j['reserva'] as Map).cast<String, dynamic>()),
        Pago.fromJson((j['pago'] as Map).cast<String, dynamic>()),
        j['url_pago'] as String?,
      );
}

/// Datos del formulario de registro.
class DatosRegistro {
  final String nombre;
  final String correo;
  final String contrasena;
  final String telefono;
  final String rol;
  final String? universidad;
  final String? captchaToken; // lo entrega el widget de Turnstile

  const DatosRegistro({
    required this.nombre,
    required this.correo,
    required this.contrasena,
    required this.telefono,
    required this.rol,
    this.universidad,
    this.captchaToken,
  });

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'correo': correo,
        'contrasena': contrasena,
        'telefono': telefono,
        'rol': rol,
        if (universidad != null && universidad!.isNotEmpty) 'universidad': universidad,
        if (captchaToken != null) 'captcha_token': captchaToken,
      };
}

/// GET /captcha/config: si el backend exige captcha y con qué clave pública.
class ConfigCaptcha {
  final bool activo;
  final String? claveSitio;
  const ConfigCaptcha(this.activo, this.claveSitio);
  static const apagado = ConfigCaptcha(false, null);
}

/// Datos que arma el asistente de publicación (A04–A09).
class NuevoInmueble {
  String titulo = '';
  String descripcion = '';
  int precio = 0;
  String tipo = 'habitacion';
  String direccion = '';
  String barrio = '';
  double? latitud;
  double? longitud;
  Especificaciones especificaciones = Especificaciones();
  List<Foto> fotos = [];
  List<String> requisitos = [];

  Map<String, dynamic> toJson() => {
        'titulo': titulo,
        'descripcion': descripcion,
        'precio': precio,
        'tipo': tipo,
        'direccion': direccion,
        'barrio': barrio,
        if (latitud != null && longitud != null) 'latitud': latitud,
        if (latitud != null && longitud != null) 'longitud': longitud,
        'especificaciones': especificaciones.toJson(),
        'fotografias': fotos.map((f) => f.toJson()).toList(),
        'requisitos': requisitos,
      };
}

/// Filtros de búsqueda (E02–E03). Se convierten en query params de GET /inmuebles.
class Filtros {
  String texto;
  String? tipo;
  int? precioMin;
  int? precioMax;
  String? barrio;
  bool wifi;
  bool mascotas;

  Filtros({
    this.texto = '',
    this.tipo,
    this.precioMin,
    this.precioMax,
    this.barrio,
    this.wifi = false,
    this.mascotas = false,
  });

  int get activos => [tipo != null, precioMin != null, precioMax != null, (barrio ?? '').isNotEmpty, wifi, mascotas]
      .where((x) => x)
      .length;

  Filtros copia() => Filtros(
        texto: texto,
        tipo: tipo,
        precioMin: precioMin,
        precioMax: precioMax,
        barrio: barrio,
        wifi: wifi,
        mascotas: mascotas,
      );

  Map<String, String> aQuery() => {
        if (texto.trim().isNotEmpty) 'texto': texto.trim(),
        if (tipo != null) 'tipo': tipo!,
        if (precioMin != null) 'precio_min': '$precioMin',
        if (precioMax != null) 'precio_max': '$precioMax',
        if ((barrio ?? '').trim().isNotEmpty) 'barrio': barrio!.trim(),
        if (wifi) 'wifi': 'true',
        if (mascotas) 'mascotas': 'true',
      };
}

/// Una parte de un listado paginado: los elementos y cuántos hay en total en el servidor.
class Pagina<T> {
  final List<T> elementos;
  final int total;
  const Pagina(this.elementos, this.total);

  bool get hayMas => elementos.length < total;
}

// ---------- Asistente con IA ----------

/// Resultado de POST /ia/busqueda: los filtros que la IA entendió de la frase.
class BusquedaIA {
  final Filtros filtros;
  final bool entendido;
  final String fuente; // "gemini" o "reglas"

  BusquedaIA(this.filtros, this.entendido, this.fuente);

  factory BusquedaIA.fromJson(Map<String, dynamic> j) => BusquedaIA(
        Filtros(
          texto: (j['texto'] as String?) ?? '',
          tipo: j['tipo'] as String?,
          precioMin: (j['precio_min'] as num?)?.toInt(),
          precioMax: (j['precio_max'] as num?)?.toInt(),
          barrio: j['barrio'] as String?,
          wifi: j['wifi'] == true,
          mascotas: j['mascotas'] == true,
        ),
        j['entendido'] == true,
        (j['fuente'] as String?) ?? 'reglas',
      );
}

/// Resultado de POST /ia/descripcion.
class DescripcionIA {
  final String titulo;
  final String descripcion;
  final String fuente;

  DescripcionIA(this.titulo, this.descripcion, this.fuente);

  factory DescripcionIA.fromJson(Map<String, dynamic> j) =>
      DescripcionIA(j['titulo'] as String, j['descripcion'] as String, (j['fuente'] as String?) ?? 'reglas');
}
