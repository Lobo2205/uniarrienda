/// Error que la app muestra al usuario. `codigo` es el estado HTTP (0 = sin conexión).
class ErrorApi implements Exception {
  final String mensaje;
  final int codigo;
  const ErrorApi(this.mensaje, [this.codigo = 0]);

  bool get noAutorizado => codigo == 401;

  @override
  String toString() => mensaje;
}
