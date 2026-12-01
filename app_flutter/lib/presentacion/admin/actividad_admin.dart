import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos_admin.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import 'comunes_admin.dart';
import '../../nucleo/i18n.dart';

/// AD04 · Actividad: solicitudes, reservas y pagos de toda la plataforma (solo lectura).
/// [vistaInicial] tiene la forma 'vista' o 'vista:estado' (por ejemplo 'pagos:aprobado').
class ActividadAdmin extends StatefulWidget {
  final String? vistaInicial;
  const ActividadAdmin({super.key, this.vistaInicial});

  @override
  State<ActividadAdmin> createState() => _ActividadAdminState();
}

class _ActividadAdminState extends State<ActividadAdmin> {
  static const _vistas = ['solicitudes', 'reservas', 'pagos'];
  static const _estados = {
    'solicitudes': ['pendiente', 'aprobada', 'rechazada', 'cancelada'],
    'reservas': ['activa', 'confirmada', 'cancelada'],
    'pagos': ['sin_iniciar', 'pendiente', 'confirmando', 'aprobado', 'rechazado'],
  };

  late String _vista;
  String? _estado;

  @override
  void initState() {
    super.initState();
    final partes = (widget.vistaInicial ?? '').split(':');
    _vista = _vistas.contains(partes.first) ? partes.first : 'solicitudes';
    _estado = partes.length > 1 ? partes[1] : null;
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioAdmin>();
    final opciones = <(String?, String)>[
      (null, tr('Todos')),
      for (final e in _estados[_vista]!) (e, EtiquetaEstado.estilo(e).$1),
    ];

    return SafeArea(
      child: Column(children: [
        EncabezadoAdmin(tr('Actividad'), tr('Lo que pasa entre estudiantes y arrendadores')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 'solicitudes', label: Text(tr('Solicitudes'))),
                ButtonSegment(value: 'reservas', label: Text(tr('Reservas'))),
                ButtonSegment(value: 'pagos', label: Text(tr('Pagos'))),
              ],
              selected: {_vista},
              onSelectionChanged: (s) => setState(() {
                _vista = s.first;
                _estado = null;
              }),
            ),
          ),
        ),
        FiltrosAdmin<String?>(opciones: opciones, actual: _estado, alElegir: (e) => setState(() => _estado = e)),
        Expanded(
          child: switch (_vista) {
            'reservas' => CargaPaginada<ReservaAdmin>(
                key: ValueKey('r|$_estado'),
                cargar: (desde) => repo.reservas(estado: _estado, desde: desde),
                constructor: (context, lista, total, recargar, pie) => _lista(lista, recargar, _reserva, pie: pie),
              ),
            'pagos' => CargaPaginada<PagoAdmin>(
                key: ValueKey('p|$_estado'),
                cargar: (desde) => repo.pagos(estado: _estado, desde: desde),
                constructor: (context, lista, total, recargar, pie) =>
                    _lista(lista, recargar, _pago, encabezado: _totalPagos(lista, total), pie: pie),
              ),
            _ => CargaPaginada<SolicitudAdmin>(
                key: ValueKey('s|$_estado'),
                cargar: (desde) => repo.solicitudes(estado: _estado, desde: desde),
                constructor: (context, lista, total, recargar, pie) => _lista(lista, recargar, _solicitud, pie: pie),
              ),
          },
        ),
      ]),
    );
  }

  Widget _lista<T>(List<T> lista, Future<void> Function() recargar, Widget Function(T) fila,
      {Widget? encabezado, Widget? pie}) {
    if (lista.isEmpty) {
      return EstadoVacio(
          icono: Icons.receipt_long_outlined, titulo: tr('Nada por aquí'), mensaje: tr('No hay registros con ese estado.'));
    }
    return RefreshIndicator(
      onRefresh: recargar,
      child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
        if (encabezado != null) encabezado,
        for (final x in lista) fila(x),
        if (pie != null) pie,
      ]),
    );
  }

  Widget _totalPagos(List<PagoAdmin> lista, int cuantos) {
    final total = lista.where((p) => p.estado == 'aprobado').fold<int>(0, (a, p) => a + p.monto);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(tr('{0} pago(s) · aprobados en lo cargado: {1}', {'0': cuantos, '1': pesos(total)}),
          style: fuente(tamano: 13, peso: FontWeight.w600, color: C.verde700)),
    );
  }

  Widget _solicitud(SolicitudAdmin s) => TarjetaAdmin(
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('#${s.id} · ${s.estudianteNombre}', style: fuente(tamano: 15, peso: FontWeight.w700)),
              LineaAdmin(Icons.apartment_outlined, s.inmuebleTitulo),
              LineaAdmin(Icons.key_outlined, tr('Arrendador: {0}', {'0': s.arrendadorNombre})),
              LineaAdmin(Icons.calendar_today_outlined, fecha(s.fecha)),
            ]),
          ),
          EtiquetaEstado(s.estado),
        ]),
      );

  Widget _reserva(ReservaAdmin r) => TarjetaAdmin(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('#${r.id} · ${r.inmuebleTitulo}', style: fuente(tamano: 15, peso: FontWeight.w700))),
            Text(pesos(r.monto), style: fuente(tamano: 15, peso: FontWeight.w800, color: C.verde700)),
          ]),
          LineaAdmin(Icons.school_outlined, tr('Estudiante: {0}', {'0': r.estudianteNombre})),
          LineaAdmin(Icons.key_outlined, tr('Arrendador: {0}', {'0': r.arrendadorNombre})),
          LineaAdmin(Icons.event_outlined, tr('Inicia: {0}', {'0': fecha(r.fechaInicio)})),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            EtiquetaEstado(r.estado),
            if (r.pagoEstado != null) ...[
              Text(tr('Pago:'), style: fuente(tamano: 12, color: C.n600)),
              EtiquetaEstado(r.pagoEstado!),
            ],
          ]),
        ]),
      );

  Widget _pago(PagoAdmin p) => TarjetaAdmin(
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(pesos(p.monto), style: fuente(tamano: 17, peso: FontWeight.w800, color: C.verde700)),
              LineaAdmin(Icons.apartment_outlined, p.inmuebleTitulo),
              LineaAdmin(Icons.swap_horiz, '${p.estudianteNombre} → ${p.arrendadorNombre}'),
              LineaAdmin(Icons.credit_card, '${p.pasarela}${p.fechaPago != null ? ' · ${fecha(p.fechaPago!)}' : ''}'),
            ]),
          ),
          EtiquetaEstado(p.estado),
        ]),
      );
}
