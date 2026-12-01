import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/errores.dart';
import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// E12–E13 / A15–A16 · Reserva y pago.
///
/// Flujo V7: el arrendador inicia el pago (crea la sesión en Stripe) y el estudiante
/// paga desde aquí con el botón "Pagar ahora", que abre la página de Stripe.
/// Cuando el estudiante vuelve a la app, la pantalla se recarga sola (WidgetsBindingObserver)
/// y muestra el estado que dejó el webhook.
class ReservaPantalla extends StatefulWidget {
  final Solicitud solicitud;
  const ReservaPantalla({super.key, required this.solicitud});

  @override
  State<ReservaPantalla> createState() => _ReservaPantallaState();
}

class _ReservaPantallaState extends State<ReservaPantalla> with WidgetsBindingObserver {
  ReservaConPago? _rp;
  Object? _error;
  bool _cambio = false; // avisa a la pantalla anterior que debe recargar su lista

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recargar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al volver desde el navegador (Stripe), se recarga para ver el estado que dejó el webhook.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _recargar();
  }

  RepositorioSolicitudes get _repo => context.read<RepositorioSolicitudes>();

  Future<void> _recargar() async {
    try {
      final rp = await _repo.reservaPorSolicitud(widget.solicitud.id);
      if (!mounted) return;
      setState(() {
        _rp = rp;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  Future<void> _pagar(String url) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) mostrarError(context, ErrorApi(tr('No se pudo abrir la página de pago.')));
  }

  Future<void> _iniciarPago(Reserva r) async {
    try {
      await _repo.iniciarPago(r.id);
      _cambio = true;
      if (!mounted) return;
      mostrarOk(context, tr('Pago iniciado. El estudiante ya puede pagar desde su app.'));
      await _recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _cancelar(Reserva r) async {
    final si = await confirmar(context,
        titulo: tr('Cancelar reserva'),
        mensaje: tr('La reserva quedará cancelada y no se podrá pagar. ¿Continuar?'),
        si: tr('Cancelar reserva'),
        peligro: true);
    if (!si) return;
    try {
      await _repo.cancelarReserva(r.id);
      _cambio = true;
      if (!mounted) return;
      mostrarOk(context, tr('Reserva cancelada'));
      await _recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esArrendador = context.read<Sesion>().usuario!.esArrendador;
    final rp = _rp;
    final Widget cuerpo;
    if (rp == null && _error != null) {
      cuerpo = VistaError(mensaje: textoError(_error!), alReintentar: _recargar);
    } else if (rp == null) {
      cuerpo = const Center(child: CircularProgressIndicator());
    } else {
      cuerpo = _detalle(rp, esArrendador);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _cambio);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Reserva')),
          actions: [IconButton(onPressed: _recargar, icon: const Icon(Icons.refresh), tooltip: tr('Actualizar'))],
        ),
        body: cuerpo,
        bottomNavigationBar: rp == null ? null : _acciones(rp, esArrendador),
      ),
    );
  }

  Widget _detalle(ReservaConPago rp, bool esArrendador) {
    final s = widget.solicitud;
    final r = rp.reserva;
    final p = rp.pago;
    final confirmada = r.estado == 'confirmada';
    final cancelada = r.estado == 'cancelada';
    final pagoAbierto = p.estado == 'pendiente' || p.estado == 'confirmando';

    final Widget aviso;
    if (confirmada) {
      aviso = AvisoInfo.exito(tr('¡Pago aprobado! La reserva está confirmada y el inmueble quedó como no disponible.'));
    } else if (cancelada) {
      aviso = AvisoInfo(tr('Esta reserva fue cancelada.'), icono: Icons.block, fondo: C.n100, color: C.n600);
    } else if (p.estado == 'rechazado') {
      aviso = AvisoInfo(
          tr('El pago fue rechazado o expiró. {0}', {'0': esArrendador ? tr('Puedes iniciarlo de nuevo.') : tr('Pide al arrendador que lo inicie de nuevo.')}),
          icono: Icons.error_outline,
          fondo: C.rojo50,
          color: C.rojo700);
    } else if (pagoAbierto) {
      aviso = AvisoInfo(esArrendador
          ? tr('Pago iniciado. Esperando a que el estudiante pague.')
          : tr('Ya puedes pagar. Al terminar en Stripe, vuelve a la app: el estado se actualiza solo.'));
    } else {
      aviso = AvisoInfo.alerta(esArrendador
          ? tr('Inicia el pago para que el estudiante pueda pagar desde su app.')
          : tr('Tu solicitud fue aprobada. Espera a que el arrendador inicie el pago.'));
    }

    return RefreshIndicator(
      onRefresh: _recargar,
      child: ListView(padding: const EdgeInsets.all(24), children: [
        MiniInmueble(
          foto: s.inmuebleFoto,
          titulo: s.inmuebleTitulo ?? tr('Inmueble #{0}', {'0': s.inmuebleId}),
          subtitulo: esArrendador ? (s.estudianteNombre ?? tr('Estudiante')) : tr('Reserva #{0}', {'0': r.id}),
          derecha: EtiquetaEstado(r.estado),
        ),
        const SizedBox(height: 20),
        aviso,
        const SizedBox(height: 24),
        TituloSeccion(tr('Resumen')),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            FilaDato(tr('Fecha de inicio'), fecha(r.fechaInicio)),
            const Divider(),
            FilaDato(tr('Estado del pago'), EtiquetaEstado.estilo(p.estado).$1),
            const Divider(),
            FilaDato(tr('Pasarela'), p.pasarela.isEmpty ? '—' : p.pasarela),
            if (p.fechaPago != null) ...[const Divider(), FilaDato(tr('Fecha de pago'), fecha(p.fechaPago!))],
            const Divider(),
            FilaDato(tr('Total primer mes'), pesos(r.monto), resaltar: true),
          ]),
        ),
        const SizedBox(height: 24),
        TituloSeccion(tr('Progreso')),
        Pasos([
          (tr('Solicitud aprobada'), fecha(r.fechaCreacion), true),
          (tr('Pago iniciado'), tr('Lo inicia el arrendador'), p.estado != 'sin_iniciar'),
          (tr('Pago aprobado'), tr('Stripe confirma el pago'), p.estado == 'aprobado'),
          (tr('Reserva confirmada'), tr('Listo para mudarse'), confirmada),
        ]),
      ]),
    );
  }

  Widget? _acciones(ReservaConPago rp, bool esArrendador) {
    final r = rp.reserva;
    final p = rp.pago;
    if (r.estado != 'activa') return null;

    final botones = <Widget>[];
    if (esArrendador && (p.estado == 'sin_iniciar' || p.estado == 'rechazado')) {
      botones.add(BotonCarga(texto: tr('Iniciar pago'), icono: Icons.payments_outlined, accion: () => _iniciarPago(r)));
    }
    if (!esArrendador && rp.urlPago != null) {
      botones.add(BotonCarga(
        texto: tr('Pagar ahora · {0}', {'0': pesos(r.monto)}),
        icono: Icons.credit_card,
        accion: () => _pagar(rp.urlPago!),
      ));
    }
    botones.add(TextButton(
      onPressed: () => _cancelar(r),
      child: Text(tr('Cancelar reserva'), style: fuente(tamano: 14, peso: FontWeight.w600, color: C.rojo700)),
    ));

    return BarraAccion(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var k = 0; k < botones.length; k++) ...[if (k > 0) const SizedBox(height: 6), botones[k]],
      ]),
    );
  }
}
