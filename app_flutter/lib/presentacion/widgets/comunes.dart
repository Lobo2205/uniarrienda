import 'package:flutter/material.dart';

import '../../dominio/errores.dart';
import '../../dominio/modelos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../../nucleo/i18n.dart';

// ---------------------------------------------------------------------------
// Carga asíncrona con estados: cargando / error con reintento / datos.
// ---------------------------------------------------------------------------
class CargaAsync<T> extends StatefulWidget {
  final Future<T> Function() cargar;
  final Widget Function(BuildContext context, T datos, Future<void> Function() recargar) constructor;

  const CargaAsync({super.key, required this.cargar, required this.constructor});

  @override
  State<CargaAsync<T>> createState() => CargaAsyncState<T>();
}

class CargaAsyncState<T> extends State<CargaAsync<T>> {
  T? _datos;
  Object? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    recargar();
  }

  Future<void> recargar() async {
    if (!mounted) return;
    setState(() {
      _cargando = _datos == null;
      _error = null;
    });
    try {
      final d = await widget.cargar();
      if (!mounted) return;
      setState(() {
        _datos = d;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error != null && _datos == null) {
      return VistaError(mensaje: _error is ErrorApi ? (_error as ErrorApi).mensaje : '$_error', alReintentar: recargar);
    }
    return widget.constructor(context, _datos as T, recargar);
  }
}

// ---------------------------------------------------------------------------
// Listado paginado con "Ver más" (agregado tras las pruebas de carga: antes
// cada lista traía toda la base de una vez).
// ---------------------------------------------------------------------------
class CargaPaginada<T> extends StatefulWidget {
  /// Pide una página empezando en [desde].
  final Future<Pagina<T>> Function(int desde) cargar;

  /// Arma la lista. [pie] va al final: muestra "Mostrando X de Y" y el botón "Ver más".
  final Widget Function(BuildContext context, List<T> elementos, int total, Future<void> Function() recargar, Widget pie)
      constructor;

  const CargaPaginada({super.key, required this.cargar, required this.constructor});

  @override
  State<CargaPaginada<T>> createState() => _CargaPaginadaState<T>();
}

class _CargaPaginadaState<T> extends State<CargaPaginada<T>> {
  Pagina<T>? _pagina;
  Object? _error;
  Object? _errorMas;
  bool _cargandoMas = false;

  @override
  void initState() {
    super.initState();
    recargar();
  }

  Future<void> recargar() async {
    setState(() => _error = null);
    try {
      final p = await widget.cargar(0);
      if (mounted) setState(() => _pagina = p);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _verMas() async {
    final actual = _pagina;
    if (actual == null || _cargandoMas) return;
    setState(() {
      _cargandoMas = true;
      _errorMas = null;
    });
    try {
      final sig = await widget.cargar(actual.elementos.length);
      if (mounted) setState(() => _pagina = Pagina([...actual.elementos, ...sig.elementos], sig.total));
    } catch (e) {
      if (mounted) setState(() => _errorMas = e);
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  Widget _pie() {
    final p = _pagina!;
    if (p.total == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(children: [
        Text(tr('Mostrando {0} de {1}', {'0': p.elementos.length, '1': p.total}), style: fuente(tamano: 13, color: C.n600)),
        if (p.hayMas) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _cargandoMas ? null : _verMas,
            child: Text(_cargandoMas ? tr('Cargando…') : tr('Ver más')),
          ),
        ],
        if (_errorMas != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(textoError(_errorMas!), style: fuente(tamano: 13, color: C.rojo700)),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _pagina;
    if (p == null && _error != null) return VistaError(mensaje: textoError(_error!), alReintentar: recargar);
    if (p == null) return const Center(child: CircularProgressIndicator());
    return widget.constructor(context, p.elementos, p.total, recargar, _pie());
  }
}

// ---------------------------------------------------------------------------
// Imagen de red con placeholder y manejo de error.
// ---------------------------------------------------------------------------
class FotoRed extends StatelessWidget {
  final String? url;
  final double? alto;
  final double? ancho;
  final double radio;

  const FotoRed(this.url, {super.key, this.alto, this.ancho, this.radio = 12});

  @override
  Widget build(BuildContext context) {
    final vacio = Container(
      height: alto,
      width: ancho,
      color: C.n100,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: C.n400, size: 32),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: url == null
          ? vacio
          : Image.network(
              urlImagen(url!),
              height: alto,
              width: ancho,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => vacio,
              loadingBuilder: (c, child, p) => p == null ? child : vacio,
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tarjeta de inmueble (resultados de búsqueda, inicio).
// ---------------------------------------------------------------------------
class TarjetaInmueble extends StatelessWidget {
  final Inmueble inmueble;
  final VoidCallback onTap;
  final Widget? pie;

  const TarjetaInmueble({super.key, required this.inmueble, required this.onTap, this.pie});

  @override
  Widget build(BuildContext context) {
    final i = inmueble;
    final e = i.especificaciones;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: C.n0,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.n100),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                FotoRed(i.portada, alto: 170, ancho: double.infinity, radio: 16),
                Positioned(
                  left: 12,
                  top: 12,
                  child: _Pastilla(texto: tipoInmueble(i.tipo), fondo: C.n0, color: C.n900),
                ),
                if (!i.disponible)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: _Pastilla(texto: tr('No disponible'), fondo: C.rojo50, color: C.rojo700),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: fuente(tamano: 16, peso: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.place_outlined, size: 16, color: C.verde500),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(i.barrio, maxLines: 1, overflow: TextOverflow.ellipsis, style: fuente(tamano: 13, color: C.n600)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Text(pesos(i.precio), style: fuente(tamano: 18, peso: FontWeight.w800, color: C.verde700)),
                    Text(' /mes', style: fuente(tamano: 13, color: C.n600)),
                    const Spacer(),
                    _Mini(Icons.bed_outlined, '${e.habitaciones}'),
                    _Mini(Icons.bathtub_outlined, '${e.banos}'),
                    if (e.wifi) const _Mini(Icons.wifi, ''),
                  ]),
                  if (pie != null) ...[const SizedBox(height: 10), pie!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  final IconData icono;
  final String texto;
  const _Mini(this.icono, this.texto);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Row(children: [
          Icon(icono, size: 16, color: C.n600),
          if (texto.isNotEmpty) ...[const SizedBox(width: 3), Text(texto, style: fuente(tamano: 13, color: C.n600))],
        ]),
      );
}

class _Pastilla extends StatelessWidget {
  final String texto;
  final Color fondo;
  final Color color;
  const _Pastilla({required this.texto, required this.fondo, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(999)),
        child: Text(texto, style: fuente(tamano: 12, peso: FontWeight.w600, color: color)),
      );
}

// ---------------------------------------------------------------------------
// Etiqueta de estado (solicitud, reserva, pago).
// ---------------------------------------------------------------------------
class EtiquetaEstado extends StatelessWidget {
  final String estado;
  const EtiquetaEstado(this.estado, {super.key});

  static (String, Color, Color) estilo(String estado) => switch (estado) {
        'pendiente' => (tr('Pendiente'), C.amarillo50, C.ambar700),
        'aprobada' => (tr('Aprobada'), C.verde50, C.verde700),
        'rechazada' => (tr('Rechazada'), C.rojo50, C.rojo700),
        'cancelada' => (tr('Cancelada'), C.n100, C.n600),
        'activa' => (tr('Activa'), C.azul50, C.azul700),
        'confirmada' => (tr('Confirmada'), C.verde50, C.verde700),
        'sin_iniciar' => (tr('Sin iniciar'), C.n100, C.n600),
        'confirmando' => (tr('Confirmando'), C.azul50, C.azul700),
        'aprobado' => (tr('Aprobado'), C.verde50, C.verde700),
        'rechazado' => (tr('Rechazado'), C.rojo50, C.rojo700),
        'publicado' => (tr('Publicado'), C.verde50, C.verde700),
        'suspendido' => (tr('Suspendido'), C.rojo50, C.rojo700),
        'estudiante' => (tr('Estudiante'), C.azul50, C.azul700),
        'arrendador' => (tr('Arrendador'), C.verde50, C.verde700),
        'administrador' => (tr('Administrador'), C.amarillo50, C.ambar700),
        _ => (estado, C.n100, C.n600),
      };

  @override
  Widget build(BuildContext context) {
    final (texto, fondo, color) = estilo(estado);
    return _Pastilla(texto: texto, fondo: fondo, color: color);
  }
}

// ---------------------------------------------------------------------------
// Chip seleccionable (filtros, tipo de inmueble).
// ---------------------------------------------------------------------------
class ChipSel extends StatelessWidget {
  final String texto;
  final bool activo;
  final VoidCallback onTap;
  final IconData? icono;

  const ChipSel({super.key, required this.texto, required this.activo, required this.onTap, this.icono});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: activo ? C.verde600 : C.n0,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: activo ? C.verde600 : C.n200),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icono != null) ...[Icon(icono, size: 16, color: activo ? C.blanco : C.n600), const SizedBox(width: 6)],
          Text(texto, style: fuente(tamano: 13, peso: FontWeight.w600, color: activo ? C.blanco : C.n900)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Estados vacíos y de error.
// ---------------------------------------------------------------------------
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String mensaje;
  final String? textoAccion;
  final VoidCallback? accion;

  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.mensaje,
    this.textoAccion,
    this.accion,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: C.verde50, shape: BoxShape.circle),
            child: Icon(icono, size: 40, color: C.verde500),
          ),
          const SizedBox(height: 16),
          Text(titulo, textAlign: TextAlign.center, style: fuente(tamano: 18, peso: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(mensaje, textAlign: TextAlign.center, style: fuente(tamano: 14, color: C.n600, alto: 1.4)),
          if (accion != null) ...[
            const SizedBox(height: 20),
            SizedBox(width: 220, child: FilledButton(onPressed: accion, child: Text(textoAccion ?? tr('Continuar')))),
          ],
        ]),
      ),
    );
  }
}

class VistaError extends StatelessWidget {
  final String mensaje;
  final Future<void> Function() alReintentar;
  const VistaError({super.key, required this.mensaje, required this.alReintentar});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: C.rojo50, shape: BoxShape.circle),
            child: Icon(Icons.cloud_off_rounded, size: 40, color: C.rojo700),
          ),
          const SizedBox(height: 16),
          Text(tr('Algo salió mal'), style: fuente(tamano: 18, peso: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(mensaje, textAlign: TextAlign.center, style: fuente(tamano: 14, color: C.n600, alto: 1.4)),
          const SizedBox(height: 20),
          SizedBox(
            width: 200,
            child: OutlinedButton.icon(
              onPressed: alReintentar,
              icon: const Icon(Icons.refresh),
              label: Text(tr('Reintentar')),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Recuadro informativo (azul), de advertencia (ámbar) o éxito (verde).
class AvisoInfo extends StatelessWidget {
  final String texto;
  final IconData icono;
  final Color? fondo; // null = el color de la variante (los colores dependen del tema)
  final Color? color;
  final int _variante; // 0 info (azul), 1 alerta (ámbar), 2 éxito (verde)

  const AvisoInfo(this.texto, {super.key, this.icono = Icons.info_outline, this.fondo, this.color}) : _variante = 0;

  const AvisoInfo.alerta(this.texto, {super.key})
      : icono = Icons.schedule,
        fondo = null,
        color = null,
        _variante = 1;

  const AvisoInfo.exito(this.texto, {super.key})
      : icono = Icons.check_circle_outline,
        fondo = null,
        color = null,
        _variante = 2;

  @override
  Widget build(BuildContext context) {
    final f = fondo ?? [C.azul50, C.amarillo50, C.verde50][_variante];
    final c = color ?? [C.azul700, C.ambar700, C.verde700][_variante];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: f, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icono, size: 20, color: c),
        const SizedBox(width: 10),
        Expanded(child: Text(texto, style: fuente(tamano: 13, color: c, alto: 1.4))),
      ]),
    );
  }
}

/// Línea de tiempo vertical (estado de solicitud → reserva → pago).
class Pasos extends StatelessWidget {
  final List<(String, String, bool)> pasos; // (título, detalle, hecho)
  const Pasos(this.pasos, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var k = 0; k < pasos.length; k++)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Column(children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: pasos[k].$3 ? C.verde600 : C.n0,
                    shape: BoxShape.circle,
                    border: Border.all(color: pasos[k].$3 ? C.verde600 : C.n200, width: 2),
                  ),
                  child: pasos[k].$3 ? const Icon(Icons.check, size: 14, color: C.blanco) : null,
                ),
                if (k < pasos.length - 1)
                  Expanded(child: Container(width: 2, color: pasos[k].$3 ? C.verde600 : C.n200)),
              ]),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(pasos[k].$1,
                        style: fuente(tamano: 14, peso: FontWeight.w700, color: pasos[k].$3 ? C.n900 : C.n600)),
                    const SizedBox(height: 2),
                    Text(pasos[k].$2, style: fuente(tamano: 13, color: C.n600)),
                  ]),
                ),
              ),
            ]),
          ),
      ],
    );
  }
}

/// Fila etiqueta / valor.
class FilaDato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool resaltar;
  const FilaDato(this.etiqueta, this.valor, {super.key, this.resaltar = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Expanded(child: Text(etiqueta, style: fuente(tamano: 14, color: C.n600))),
          Text(valor,
              style: fuente(
                  tamano: resaltar ? 17 : 14,
                  peso: resaltar ? FontWeight.w800 : FontWeight.w600,
                  color: resaltar ? C.verde700 : C.n900)),
        ]),
      );
}

/// Resumen compacto de un inmueble (foto + título + precio) para solicitudes y reservas.
class MiniInmueble extends StatelessWidget {
  final String? foto;
  final String titulo;
  final int? precio;
  final String? subtitulo;
  final Widget? derecha;
  final VoidCallback? onTap;

  const MiniInmueble({super.key, this.foto, required this.titulo, this.precio, this.subtitulo, this.derecha, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: C.n0,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.n100),
        ),
        child: Row(children: [
          FotoRed(foto, alto: 64, ancho: 64, radio: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: fuente(tamano: 15, peso: FontWeight.w700)),
              if (subtitulo != null) ...[
                const SizedBox(height: 2),
                Text(subtitulo!, maxLines: 1, overflow: TextOverflow.ellipsis, style: fuente(tamano: 13, color: C.n600)),
              ],
              if (precio != null) ...[
                const SizedBox(height: 2),
                Text(tr('{0} /mes', {'0': pesos(precio!)}), style: fuente(tamano: 14, peso: FontWeight.w700, color: C.verde700)),
              ],
            ]),
          ),
          if (derecha != null) ...[const SizedBox(width: 8), derecha!],
        ]),
      ),
    );
  }
}

/// Barra inferior fija con el botón principal de la pantalla.
class BarraAccion extends StatelessWidget {
  final Widget child;
  const BarraAccion({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        decoration: BoxDecoration(
          color: C.n0,
          border: Border(top: BorderSide(color: C.n100)),
        ),
        child: SafeArea(top: false, child: child),
      );
}

/// Botón principal con indicador de carga mientras se ejecuta la acción.
class BotonCarga extends StatefulWidget {
  final String texto;
  final Future<void> Function()? accion;
  final bool secundario;
  final IconData? icono;

  const BotonCarga({super.key, required this.texto, required this.accion, this.secundario = false, this.icono});

  @override
  State<BotonCarga> createState() => _BotonCargaState();
}

class _BotonCargaState extends State<BotonCarga> {
  bool _ocupado = false;

  Future<void> _tocar() async {
    setState(() => _ocupado = true);
    try {
      await widget.accion!();
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = (widget.accion == null || _ocupado) ? null : _tocar;
    final contenido = _ocupado
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: widget.secundario ? C.verde600 : C.blanco),
          )
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.icono != null) ...[Icon(widget.icono, size: 20), const SizedBox(width: 8)],
            Text(widget.texto),
          ]);
    return widget.secundario
        ? OutlinedButton(onPressed: onPressed, child: contenido)
        : FilledButton(onPressed: onPressed, child: contenido);
  }
}

/// Título de sección.
class TituloSeccion extends StatelessWidget {
  final String texto;
  final Widget? accion;
  const TituloSeccion(this.texto, {super.key, this.accion});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Expanded(child: Text(texto, style: fuente(tamano: 17, peso: FontWeight.w700))),
          if (accion != null) accion!,
        ]),
      );
}

// ---------------------------------------------------------------------------
// Mensajes y diálogos.
// ---------------------------------------------------------------------------
/// Los mensajes del backend y de la app están en español: aquí se traducen al idioma elegido.
String textoError(Object e) => e is ErrorApi ? tr(e.mensaje) : tr('Error inesperado: {0}', {'0': e});

void mostrarError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(backgroundColor: C.rojo700, content: Text(textoError(e))));
}

void mostrarOk(BuildContext context, String mensaje) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(backgroundColor: C.verde700, content: Text(mensaje)));
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String? si, // por defecto "Confirmar" en el idioma actual
  bool peligro = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: C.n0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(titulo, style: fuente(tamano: 18, peso: FontWeight.w700)),
      content: Text(mensaje, style: fuente(tamano: 14, color: C.n600, alto: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(tr('Volver'), style: fuente(tamano: 14, peso: FontWeight.w600, color: C.n600)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(si ?? tr('Confirmar'), style: fuente(tamano: 14, peso: FontWeight.w700, color: peligro ? C.rojo700 : C.verde600)),
        ),
      ],
    ),
  );
  return r ?? false;
}
