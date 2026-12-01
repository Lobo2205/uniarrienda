import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import 'detalle_solicitud_arrendador.dart';
import 'publicar.dart';
import 'shell_arrendador.dart';
import '../../nucleo/i18n.dart';

/// A01 · Panel del arrendador: resumen de inmuebles y solicitudes pendientes.
class PanelArrendador extends StatelessWidget {
  const PanelArrendador({super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Sesion>().usuario!;
    final ri = context.read<RepositorioInmuebles>();
    final rs = context.read<RepositorioSolicitudes>();

    return SafeArea(
      child: CargaAsync<(List<Inmueble>, List<Solicitud>)>(
        cargar: () async => (await ri.mios(), await rs.recibidas()),
        constructor: (context, datos, recargar) {
          final (inmuebles, solicitudes) = datos;
          final disponibles = inmuebles.where((i) => i.disponible).length;
          final pendientes = solicitudes.where((s) => s.pendiente).toList();
          final aprobadas = solicitudes.where((s) => s.aprobada).length;

          return RefreshIndicator(
            onRefresh: recargar,
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Hola, {0}', {'0': u.nombre.split(' ').first}), style: fuente(tamano: 22, peso: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(tr('Así van tus arriendos'), style: fuente(tamano: 14, color: C.n600)),
                  ]),
                ),
                CircleAvatar(
                  radius: 22,
                  backgroundColor: C.verde50,
                  child: Text(iniciales(u.nombre), style: fuente(tamano: 15, peso: FontWeight.w800, color: C.verde700)),
                ),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                _Dato('${inmuebles.length}', tr('Inmuebles'), Icons.apartment_outlined, C.verde50, C.verde700),
                const SizedBox(width: 12),
                _Dato('$disponibles', tr('Disponibles'), Icons.check_circle_outline, C.azul50, C.azul700),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _Dato('${pendientes.length}', tr('Pendientes'), Icons.schedule, C.amarillo50, C.ambar700),
                const SizedBox(width: 12),
                _Dato('$aprobadas', tr('Aprobadas'), Icons.verified_outlined, C.verde50, C.verde700),
              ]),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () async {
                  final ok = await Navigator.push<bool>(
                      context, MaterialPageRoute(builder: (_) => const PublicarPantalla()));
                  if (ok == true) await recargar();
                },
                icon: const Icon(Icons.add),
                label: Text(tr('Publicar inmueble')),
              ),
              const SizedBox(height: 28),
              TituloSeccion(tr('Solicitudes por revisar'),
                  accion: TextButton(onPressed: () => pestanaArrendador.value = 2, child: Text(tr('Ver todas')))),
              if (pendientes.isEmpty)
                AvisoInfo(tr('No tienes solicitudes pendientes por ahora.'))
              else
                for (final s in pendientes.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MiniInmueble(
                      foto: s.inmuebleFoto,
                      titulo: s.estudianteNombre ?? tr('Estudiante #{0}', {'0': s.estudianteId}),
                      subtitulo: s.inmuebleTitulo,
                      derecha: const EtiquetaEstado('pendiente'),
                      onTap: () async {
                        final cambio = await Navigator.push<bool>(
                            context, MaterialPageRoute(builder: (_) => DetalleSolicitudArrendador(solicitud: s)));
                        if (cambio == true) await recargar();
                      },
                    ),
                  ),
            ]),
          );
        },
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  final String valor;
  final String etiqueta;
  final IconData icono;
  final Color fondo;
  final Color color;
  const _Dato(this.valor, this.etiqueta, this.icono, this.fondo, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, color: color),
            const SizedBox(height: 10),
            Text(valor, style: fuente(tamano: 26, peso: FontWeight.w800, color: color)),
            Text(etiqueta, style: fuente(tamano: 13, peso: FontWeight.w600, color: color)),
          ]),
        ),
      );
}
