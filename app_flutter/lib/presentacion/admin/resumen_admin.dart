import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/modelos_admin.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import 'comunes_admin.dart';
import 'shell_admin.dart';
import '../../nucleo/i18n.dart';

/// AD01 · Resumen del administrador: cifras de todo el sistema y solicitudes recientes.
/// Cada tarjeta lleva a la pestaña correspondiente ya filtrada.
class ResumenAdmin extends StatelessWidget {
  const ResumenAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Sesion>().usuario!;
    final repo = context.read<RepositorioAdmin>();

    return SafeArea(
      child: CargaAsync<(Estadisticas, List<SolicitudAdmin>)>(
        cargar: () async => (await repo.estadisticas(), (await repo.solicitudes()).elementos),
        constructor: (context, datos, recargar) {
          final (e, solicitudes) = datos;
          return RefreshIndicator(
            onRefresh: recargar,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Hola, {0}', {'0': u.nombre.split(' ').first}), style: fuente(tamano: 22, peso: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(tr('Así va UniArrienda'), style: fuente(tamano: 14, color: C.n600)),
                  ]),
                ),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: C.amarillo50,
                  child: Text(iniciales(u.nombre), style: fuente(tamano: 15, peso: FontWeight.w800, color: C.ambar700)),
                ),
              ]),
              const SizedBox(height: 20),
              _fila(
                _Cifra('${e.usuarios}', tr('Usuarios'), Icons.group_outlined, C.verde50, C.verde700,
                    nota: tr('{0} admin', {'0': e.administradores}), alTocar: () => irAPestanaAdmin(1)),
                _Cifra('${e.estudiantes}', tr('Estudiantes'), Icons.school_outlined, C.azul50, C.azul700,
                    alTocar: () => irAPestanaAdmin(1, filtro: 'estudiante')),
              ),
              _fila(
                _Cifra('${e.arrendadores}', tr('Arrendadores'), Icons.key_outlined, C.azul50, C.azul700,
                    alTocar: () => irAPestanaAdmin(1, filtro: 'arrendador')),
                _Cifra('${e.inmuebles}', tr('Inmuebles'), Icons.apartment_outlined, C.verde50, C.verde700,
                    nota: tr('{0} disponibles', {'0': e.inmueblesDisponibles}), alTocar: () => irAPestanaAdmin(2)),
              ),
              _fila(
                _Cifra('${e.inmueblesSuspendidos}', tr('Suspendidos'), Icons.block, C.rojo50, C.rojo700,
                    alTocar: () => irAPestanaAdmin(2, filtro: 'suspendido')),
                _Cifra('${e.solicitudesPendientes}', tr('Pendientes'), Icons.schedule, C.amarillo50, C.ambar700,
                    nota: tr('de {0} solicitudes', {'0': e.solicitudes}),
                    alTocar: () => irAPestanaAdmin(3, filtro: 'solicitudes:pendiente')),
              ),
              _fila(
                _Cifra('${e.reservas}', tr('Reservas'), Icons.event_outlined, C.n100, C.n900,
                    nota: tr('{0} confirmadas', {'0': e.reservasConfirmadas}), alTocar: () => irAPestanaAdmin(3, filtro: 'reservas')),
                _Cifra('${e.pagosAprobados}', tr('Pagos aprobados'), Icons.credit_card, C.verde50, C.verde700,
                    alTocar: () => irAPestanaAdmin(3, filtro: 'pagos:aprobado')),
              ),
              _Cifra(pesos(e.ingresos), tr('Ingresos (pagos aprobados)'), Icons.payments_outlined, C.amarillo50, C.ambar700,
                  alTocar: () => irAPestanaAdmin(3, filtro: 'pagos:aprobado')),
              const SizedBox(height: 28),
              TituloSeccion(tr('Solicitudes recientes'),
                  accion: TextButton(onPressed: () => irAPestanaAdmin(3), child: Text(tr('Ver todas')))),
              if (solicitudes.isEmpty)
                AvisoInfo(tr('Aún no hay solicitudes.'))
              else
                for (final s in solicitudes.take(5))
                  TarjetaAdmin(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.estudianteNombre, style: fuente(tamano: 15, peso: FontWeight.w700)),
                          LineaAdmin(Icons.apartment_outlined, s.inmuebleTitulo),
                          LineaAdmin(Icons.calendar_today_outlined, fecha(s.fecha)),
                        ]),
                      ),
                      EtiquetaEstado(s.estado),
                    ]),
                  ),
            ]),
          );
        },
      ),
    );
  }

  Widget _fila(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ]),
        ),
      );
}

class _Cifra extends StatelessWidget {
  final String valor;
  final String etiqueta;
  final IconData icono;
  final Color fondo;
  final Color color;
  final String? nota;
  final VoidCallback alTocar;
  const _Cifra(this.valor, this.etiqueta, this.icono, this.fondo, this.color, {this.nota, required this.alTocar});

  @override
  Widget build(BuildContext context) => Material(
        color: fondo,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icono, color: color),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(valor, style: fuente(tamano: 26, peso: FontWeight.w800, color: color)),
              ),
              Text(etiqueta, style: fuente(tamano: 13, peso: FontWeight.w600, color: color)),
              if (nota != null) Text(nota!, style: fuente(tamano: 12, color: color)),
            ]),
          ),
        ),
      );
}
