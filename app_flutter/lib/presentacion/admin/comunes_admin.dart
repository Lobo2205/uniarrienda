import 'dart:async';

import 'package:flutter/material.dart';

import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// Encabezado de las pantallas del admin: título, subtítulo y una acción opcional.
class EncabezadoAdmin extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final Widget? accion;
  const EncabezadoAdmin(this.titulo, this.subtitulo, {super.key, this.accion});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titulo, style: fuente(tamano: 22, peso: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitulo, style: fuente(tamano: 14, color: C.n600)),
            ]),
          ),
          if (accion != null) accion!,
        ]),
      );
}

/// Campo de búsqueda que avisa el texto 400 ms después de que la persona deja de escribir.
class BuscadorAdmin extends StatefulWidget {
  final String pista;
  final ValueChanged<String> alBuscar;
  const BuscadorAdmin({super.key, required this.pista, required this.alBuscar});

  @override
  State<BuscadorAdmin> createState() => _BuscadorAdminState();
}

class _BuscadorAdminState extends State<BuscadorAdmin> {
  final _texto = TextEditingController();
  Timer? _espera;

  @override
  void dispose() {
    _espera?.cancel();
    _texto.dispose();
    super.dispose();
  }

  void _cambio(String v) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), () => widget.alBuscar(v.trim()));
    setState(() {}); // para mostrar u ocultar la X
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: TextField(
          controller: _texto,
          onChanged: _cambio,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: widget.pista,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _texto.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _texto.clear();
                      _cambio('');
                    },
                  ),
          ),
        ),
      );
}

/// Fila horizontal de chips de filtro (una sola opción activa).
class FiltrosAdmin<T> extends StatelessWidget {
  final List<(T, String)> opciones;
  final T actual;
  final ValueChanged<T> alElegir;
  const FiltrosAdmin({super.key, required this.opciones, required this.actual, required this.alElegir});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 6),
          children: [
            for (final (valor, texto) in opciones)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChipSel(texto: tr(texto), activo: valor == actual, onTap: () => alElegir(valor)),
              ),
          ],
        ),
      );
}

/// Tarjeta blanca con borde para cada fila de los listados del admin.
class TarjetaAdmin extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const TarjetaAdmin({super.key, required this.child, this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: C.n0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: C.n100),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(14), child: child),
          ),
        ),
      );
}

/// Línea pequeña "etiqueta: valor" dentro de una tarjeta.
class LineaAdmin extends StatelessWidget {
  final IconData icono;
  final String texto;
  const LineaAdmin(this.icono, this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(children: [
          Icon(icono, size: 15, color: C.n600),
          const SizedBox(width: 6),
          Expanded(
            child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: fuente(tamano: 13, color: C.n600)),
          ),
        ]),
      );
}
