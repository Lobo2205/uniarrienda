import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/tema.dart';
import '../comun/detalle_inmueble.dart';
import '../widgets/comunes.dart';
import 'publicar.dart';
import '../../nucleo/i18n.dart';

/// A02 · Mis inmuebles: lista con disponibilidad, vista previa y eliminación (A10–A11).
class MisInmueblesPantalla extends StatelessWidget {
  const MisInmueblesPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioInmuebles>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Mis inmuebles'))),
      body: CargaAsync<List<Inmueble>>(
        cargar: repo.mios,
        constructor: (context, lista, recargar) {
          Future<void> publicar() async {
            final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const PublicarPantalla()));
            if (ok == true) await recargar();
          }

          if (lista.isEmpty) {
            return EstadoVacio(
              icono: Icons.apartment_outlined,
              titulo: tr('Aún no publicas inmuebles'),
              mensaje: tr('Publica tu primer inmueble y empieza a recibir solicitudes de estudiantes.'),
              textoAccion: tr('Publicar inmueble'),
              accion: publicar,
            );
          }
          return Stack(children: [
            RefreshIndicator(
              onRefresh: recargar,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
                itemCount: lista.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, k) => TarjetaInmueble(
                  inmueble: lista[k],
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => DetalleInmueblePantalla(idInmueble: lista[k].id))),
                  pie: _Gestion(inmueble: lista[k], alCambiar: recargar),
                ),
              ),
            ),
            Positioned(
              right: 24,
              bottom: 24,
              child: FloatingActionButton.extended(
                onPressed: publicar,
                backgroundColor: C.verde600,
                foregroundColor: C.blanco,
                icon: const Icon(Icons.add),
                label: Text(tr('Publicar')),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

/// Controles del arrendador sobre un inmueble: disponibilidad (A11) y eliminar (A10).
class _Gestion extends StatefulWidget {
  final Inmueble inmueble;
  final Future<void> Function() alCambiar;
  const _Gestion({required this.inmueble, required this.alCambiar});

  @override
  State<_Gestion> createState() => _GestionState();
}

class _GestionState extends State<_Gestion> {
  late bool _disponible = widget.inmueble.disponible;
  bool _ocupado = false;

  @override
  void didUpdateWidget(covariant _Gestion old) {
    super.didUpdateWidget(old);
    _disponible = widget.inmueble.disponible;
  }

  Future<void> _cambiar(bool v) async {
    setState(() {
      _disponible = v;
      _ocupado = true;
    });
    try {
      await context.read<RepositorioInmuebles>().cambiarDisponibilidad(widget.inmueble.id, v);
      if (mounted) mostrarOk(context, v ? tr('Inmueble disponible') : tr('Inmueble marcado como no disponible'));
    } catch (e) {
      if (!mounted) return;
      setState(() => _disponible = !v);
      mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _eliminar() async {
    final si = await confirmar(context,
        titulo: tr('Eliminar inmueble'),
        mensaje: tr('"{0}" dejará de aparecer en las búsquedas. Esta acción no se puede deshacer.', {'0': widget.inmueble.titulo}),
        si: tr('Eliminar'),
        peligro: true);
    if (!si || !mounted) return;
    try {
      await context.read<RepositorioInmuebles>().eliminar(widget.inmueble.id);
      if (!mounted) return;
      mostrarOk(context, tr('Inmueble eliminado'));
      await widget.alCambiar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.inmueble.estado == 'suspendido') {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: C.n100))),
        child: Row(children: [
          Icon(Icons.block, size: 18, color: C.rojo700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(tr('Suspendido por el administrador'),
                style: fuente(tamano: 13, peso: FontWeight.w600, color: C.rojo700)),
          ),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: C.n100))),
      child: Row(children: [
        Switch(value: _disponible, onChanged: _ocupado ? null : _cambiar),
        const SizedBox(width: 4),
        Expanded(
          child: Text(_disponible ? tr('Disponible') : tr('No disponible'),
              style: fuente(tamano: 13, peso: FontWeight.w600, color: _disponible ? C.verde700 : C.n600)),
        ),
        IconButton(
          tooltip: tr('Eliminar'),
          onPressed: _eliminar,
          icon: Icon(Icons.delete_outline, color: C.rojo700),
        ),
      ]),
    );
  }
}
