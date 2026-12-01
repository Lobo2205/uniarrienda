import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../dominio/errores.dart';
import '../nucleo/config.dart';
import '../nucleo/i18n.dart';

/// Cliente HTTP único de la app. Agrega el token JWT, decodifica JSON
/// y traduce cualquier fallo (sin red, 4xx, 5xx) a un [ErrorApi] legible.
class ClienteApi {
  final String base;
  final http.Client _http;
  String? token;

  ClienteApi({String? base, http.Client? cliente})
      : base = base ?? Config.urlApi,
        _http = cliente ?? http.Client();

  static const _espera = Duration(seconds: 15);

  Map<String, String> get _cabeceras => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String ruta, [Map<String, String>? query]) =>
      Uri.parse('$base$ruta').replace(queryParameters: (query == null || query.isEmpty) ? null : query);

  Future<dynamic> get(String ruta, {Map<String, String>? query}) =>
      _enviar(() => _http.get(_uri(ruta, query), headers: _cabeceras));

  /// GET de un listado paginado: devuelve las filas y el total (encabezado X-Total-Count).
  Future<(List<dynamic>, int)> getPagina(String ruta, Map<String, String> query) async {
    var total = 0;
    final datos = await _enviar(() => _http.get(_uri(ruta, query), headers: _cabeceras),
        alResponder: (r) => total = int.tryParse(r.headers['x-total-count'] ?? '') ?? 0);
    final lista = datos as List;
    return (lista, total == 0 ? lista.length : total);
  }

  Future<dynamic> post(String ruta, [Object? cuerpo]) =>
      _enviar(() => _http.post(_uri(ruta), headers: _cabeceras, body: jsonEncode(cuerpo ?? {})));

  Future<dynamic> put(String ruta, Object cuerpo) =>
      _enviar(() => _http.put(_uri(ruta), headers: _cabeceras, body: jsonEncode(cuerpo)));

  Future<dynamic> patch(String ruta, Object cuerpo) =>
      _enviar(() => _http.patch(_uri(ruta), headers: _cabeceras, body: jsonEncode(cuerpo)));

  Future<dynamic> delete(String ruta) => _enviar(() => _http.delete(_uri(ruta), headers: _cabeceras));

  /// POST multipart con el campo `archivo` (lo que espera POST /fotos).
  Future<dynamic> subirImagen(String ruta, List<int> bytes, String nombreArchivo) {
    final ext = nombreArchivo.split('.').last.toLowerCase();
    final subtipo = switch (ext) { 'png' => 'png', 'webp' => 'webp', _ => 'jpeg' };
    return _enviar(() async {
      final req = http.MultipartRequest('POST', _uri(ruta));
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.files.add(http.MultipartFile.fromBytes('archivo', bytes,
          filename: nombreArchivo, contentType: MediaType('image', subtipo)));
      return http.Response.fromStream(await _http.send(req));
    });
  }

  Future<dynamic> _enviar(Future<http.Response> Function() peticion,
      {void Function(http.Response r)? alResponder}) async {
    final http.Response r;
    try {
      r = await peticion().timeout(_espera);
    } on SocketException {
      throw ErrorApi(tr('No hay conexión con el servidor. ¿Está encendido el backend?'));
    } on TimeoutException {
      throw ErrorApi(tr('El servidor tardó demasiado en responder.'));
    } on http.ClientException {
      throw ErrorApi(tr('No se pudo conectar con el servidor.'));
    }

    final texto = utf8.decode(r.bodyBytes);
    dynamic datos;
    if (texto.isNotEmpty) {
      try {
        datos = jsonDecode(texto);
      } on FormatException {
        datos = texto;
      }
    }
    if (r.statusCode >= 200 && r.statusCode < 300) {
      alResponder?.call(r);
      return datos;
    }
    throw ErrorApi(_mensaje(datos, r.statusCode), r.statusCode);
  }

  /// FastAPI responde {"detail": "texto"} o, en errores de validación (422),
  /// {"detail": [{"loc": [...], "msg": "..."}]}.
  String _mensaje(dynamic datos, int codigo) {
    if (datos is Map && datos['detail'] != null) {
      final d = datos['detail'];
      if (d is String) return d;
      if (d is List && d.isNotEmpty && d.first is Map) {
        final primero = d.first as Map;
        final campo = (primero['loc'] is List && (primero['loc'] as List).isNotEmpty)
            ? (primero['loc'] as List).last.toString()
            : '';
        final msg = primero['msg']?.toString() ?? tr('Dato inválido');
        return campo.isEmpty ? msg : tr('Revisa el campo "{0}": {1}', {'0': campo, '1': msg});
      }
    }
    if (codigo == 401) return tr('Tu sesión expiró. Vuelve a iniciar sesión.');
    if (codigo >= 500) return tr('Error del servidor ({0}).', {'0': codigo});
    return tr('Error inesperado ({0}).', {'0': codigo});
  }
}
