import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../comun/detalle_inmueble.dart';
import '../comun/reserva.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// A14 · Detalle de una solicitud recibida: perfil del estudiante, aprobar (con fecha de inicio) o rechazar.
class DetalleSolicitudArrendador extends StatefulWidget {
  final Solicitud solicitud;
  const DetalleSolicitudArrendador({super.key, required this.solicitud});

  @override
  State<DetalleSolicitudArrendador> createState() => _DetalleSolicitudArrendadorState();
}

class _DetalleSolicitudArrendadorState extends State<DetalleSolicitudArrendador> {
  late Solicitud _s = widget.solicitud;
  bool _cambio = false;

  RepositorioSolicitudes get _repo => context.read<RepositorioSolicitudes>();

  Solicitud _conEstado(String estado) => Solicitud(
        id: _s.id,
        estudianteId: _s.estudianteId,
        inmuebleId: _s.inmuebleId,
        estado: estado,
        fecha: _s.fecha,
        inmuebleTitulo: _s.inmuebleTitulo,
        inmueblePrecio: _s.inmueblePrecio,
        inmuebleFoto: _s.inmuebleFoto,
        estudianteNombre: _s.estudianteNombre,
        estudianteUniversidad: _s.estudianteUniversidad,
      );

  Future<void> _aprobar() async {
    final hoy = DateTime.now();
    final fechaInicio = await showDatePicker(
      context: context,
      helpText: tr('Fecha de inicio del arriendo'),
      cancelText: tr('Cancelar'),
      confirmText: tr('Aprobar'),
      initialDate: hoy.add(const Duration(days: 7)),
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: 365)),
    );
    if (fechaInicio == null || !mounted) return;
    try {
      await _repo.aprobar(_s.id, fechaInicio);
      if (!mounted) return;
      _cambio = true;
      final aprobada = _conEstado('aprobada');
      setState(() => _s = aprobada);
      mostrarOk(context, tr('Solicitud aprobada. Se creó la reserva.'));
      // Siguiente paso del flujo V7: iniciar el pago desde la reserva.
      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ReservaPantalla(solicitud: aprobada)));
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _rechazar() async {
    final si = await confirmar(context,
        titulo: tr('Rechazar solicitud'),
        mensaje: tr('{0} verá la solicitud como rechazada.', {'0': _s.estudianteNombre ?? tr('El estudiante')}),
        si: tr('Rechazar'),
        peligro: true);
    if (!si || !mounted) return;
    try {
      await _repo.rechazar(_s.id);
      if (!mounted) return;
      _cambio = true;
      setState(() => _s = _conEstado('rechazada'));
      mostrarOk(context, tr('Solicitud rechazada'));
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final nombre = s.estudianteNombre ?? tr('Estudiante #{0}', {'0': s.estudianteId});
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _cambio);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(tr('Solicitud #{0}', {'0': s.id}))),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: C.verde50,
                child: Text(iniciales(nombre), style: fuente(tamano: 18, peso: FontWeight.w800, color: C.verde700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nombre, style: fuente(tamano: 17, peso: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.school_outlined, size: 16, color: C.verde500),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(s.estudianteUniversidad ?? tr('Universidad no indicada'),
                          style: fuente(tamano: 13, color: C.n600)),
                    ),
                  ]),
                ]),
              ),
              EtiquetaEstado(s.estado),
            ]),
          ),
          const SizedBox(height: 16),
          TituloSeccion(tr('Inmueble solicitado')),
          MiniInmueble(
            foto: s.inmuebleFoto,
            titulo: s.inmuebleTitulo ?? tr('Inmueble #{0}', {'0': s.inmuebleId}),
            precio: s.inmueblePrecio,
            derecha: Icon(Icons.chevron_right, color: C.n400),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => DetalleInmueblePantalla(idInmueble: s.inmuebleId))),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              FilaDato(tr('Recibida'), fecha(s.fecha)),
              const Divider(),
              FilaDato(tr('Estado'), EtiquetaEstado.estilo(s.estado).$1),
            ]),
          ),
          const SizedBox(height: 16),
          if (s.pendiente)
            AvisoInfo(tr('Al aprobar eliges la fecha de inicio. Se crea la reserva y luego inicias el pago para que el estudiante pague el primer mes desde su app.'))
          else if (s.aprobada)
            AvisoInfo.exito(tr('Solicitud aprobada. Gestiona la reserva y el pago desde aquí.')),
        ]),
        bottomNavigationBar: s.pendiente
            ? BarraAccion(
                child: Row(children: [
                  Expanded(child: BotonCarga(texto: tr('Rechazar'), secundario: true, accion: _rechazar)),
                  const SizedBox(width: 12),
                  Expanded(child: BotonCarga(texto: tr('Aprobar'), accion: _aprobar)),
                ]),
              )
            : s.aprobada
                ? BarraAccion(
                    child: FilledButton.icon(
                      onPressed: () =>
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ReservaPantalla(solicitud: s))),
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text(tr('Ver reserva y pago')),
                    ),
                  )
                : null,
      ),
    );
  }
}
