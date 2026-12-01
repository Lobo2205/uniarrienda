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

/// E11 (detalle) · Estado de una solicitud del estudiante.
/// Pendiente → puede cancelarla. Aprobada → va a la reserva para pagar.
class DetalleSolicitudEstudiante extends StatefulWidget {
  final Solicitud solicitud;
  const DetalleSolicitudEstudiante({super.key, required this.solicitud});

  @override
  State<DetalleSolicitudEstudiante> createState() => _DetalleSolicitudEstudianteState();
}

class _DetalleSolicitudEstudianteState extends State<DetalleSolicitudEstudiante> {
  late Solicitud _s = widget.solicitud;
  bool _cambio = false;

  Future<void> _cancelar() async {
    final si = await confirmar(context,
        titulo: tr('Cancelar solicitud'),
        mensaje: tr('El arrendador ya no podrá aprobarla. ¿Continuar?'),
        si: tr('Cancelar solicitud'),
        peligro: true);
    if (!si || !mounted) return;
    try {
      final s = await context.read<RepositorioSolicitudes>().cancelar(_s.id);
      if (!mounted) return;
      // La respuesta de cancelar no trae los datos enriquecidos: se conservan los que ya teníamos.
      setState(() {
        _s = Solicitud(
          id: s.id,
          estudianteId: s.estudianteId,
          inmuebleId: s.inmuebleId,
          estado: s.estado,
          fecha: s.fecha,
          inmuebleTitulo: _s.inmuebleTitulo,
          inmueblePrecio: _s.inmueblePrecio,
          inmuebleFoto: _s.inmuebleFoto,
        );
        _cambio = true;
      });
      mostrarOk(context, tr('Solicitud cancelada'));
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final (titulo, detalle) = switch (s.estado) {
      'pendiente' => (tr('Esperando respuesta'), tr('El arrendador está revisando tu solicitud.')),
      'aprobada' => (tr('¡Solicitud aprobada!'), tr('Revisa tu reserva y paga el primer mes para confirmarla.')),
      'rechazada' => (tr('Solicitud rechazada'), tr('El arrendador no aceptó esta solicitud. Sigue buscando otras opciones.')),
      _ => (tr('Solicitud cancelada'), tr('Cancelaste esta solicitud.')),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _cambio);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(tr('Solicitud #{0}', {'0': s.id}))),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          MiniInmueble(
            foto: s.inmuebleFoto,
            titulo: s.inmuebleTitulo ?? tr('Inmueble #{0}', {'0': s.inmuebleId}),
            precio: s.inmueblePrecio,
            derecha: Icon(Icons.chevron_right, color: C.n400),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => DetalleInmueblePantalla(idInmueble: s.inmuebleId))),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: Text(titulo, style: fuente(tamano: 20, peso: FontWeight.w800))),
            EtiquetaEstado(s.estado),
          ]),
          const SizedBox(height: 6),
          Text(detalle, style: fuente(tamano: 14, color: C.n600, alto: 1.4)),
          const SizedBox(height: 24),
          Pasos([
            (tr('Solicitud enviada'), fecha(s.fecha), true),
            (
              s.estado == 'rechazada' ? tr('Rechazada') : tr('Aprobada por el arrendador'),
              s.pendiente ? tr('Pendiente') : (s.estado == 'cancelada' ? tr('No aplica') : tr('Respondida')),
              s.aprobada || s.estado == 'rechazada'
            ),
            (tr('Pago del primer mes'), s.aprobada ? tr('Disponible en la reserva') : tr('Después de la aprobación'), false),
          ]),
        ]),
        bottomNavigationBar: switch (s.estado) {
          'pendiente' => BarraAccion(child: BotonCarga(texto: tr('Cancelar solicitud'), secundario: true, accion: _cancelar)),
          'aprobada' => BarraAccion(
              child: FilledButton.icon(
                onPressed: () async {
                  final cambio = await Navigator.push<bool>(
                      context, MaterialPageRoute(builder: (_) => ReservaPantalla(solicitud: s)));
                  if (cambio == true) _cambio = true;
                },
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(tr('Ver reserva y pagar')),
              ),
            ),
          _ => null,
        },
      ),
    );
  }
}
