import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import 'detalle_solicitud_estudiante.dart';
import 'shell_estudiante.dart';
import '../../nucleo/i18n.dart';

/// E11 · Mis solicitudes, con filtro por estado.
class MisSolicitudesPantalla extends StatefulWidget {
  const MisSolicitudesPantalla({super.key});

  @override
  State<MisSolicitudesPantalla> createState() => _MisSolicitudesPantallaState();
}

class _MisSolicitudesPantallaState extends State<MisSolicitudesPantalla> {
  final _carga = GlobalKey<CargaAsyncState<List<Solicitud>>>();
  String _filtro = 'todas';

  static const _filtros = {
    'todas': 'Todas',
    'pendiente': 'Pendientes',
    'aprobada': 'Aprobadas',
    'otras': 'Cerradas',
  };

  bool _pasa(Solicitud s) => switch (_filtro) {
        'todas' => true,
        'otras' => s.estado == 'rechazada' || s.estado == 'cancelada',
        _ => s.estado == _filtro,
      };

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioSolicitudes>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Mis solicitudes'))),
      body: CargaAsync<List<Solicitud>>(
        key: _carga,
        cargar: repo.mias,
        constructor: (context, todas, recargar) {
          final lista = todas.where(_pasa).toList();
          return Column(children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                children: [
                  for (final f in _filtros.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChipSel(
                        texto: tr(f.value),
                        activo: _filtro == f.key,
                        onTap: () => setState(() => _filtro = f.key),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: recargar,
                child: lista.isEmpty
                    ? ListView(children: [
                        const SizedBox(height: 40),
                        EstadoVacio(
                          icono: Icons.description_outlined,
                          titulo: todas.isEmpty ? tr('Aún no has enviado solicitudes') : tr('Nada por aquí'),
                          mensaje: todas.isEmpty
                              ? tr('Busca un inmueble y envía tu primera solicitud.')
                              : tr('No hay solicitudes con este estado.'),
                          textoAccion: todas.isEmpty ? tr('Buscar inmuebles') : null,
                          accion: todas.isEmpty ? () => pestanaEstudiante.value = 1 : null,
                        ),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        itemCount: lista.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, k) {
                          final s = lista[k];
                          return MiniInmueble(
                            foto: s.inmuebleFoto,
                            titulo: s.inmuebleTitulo ?? tr('Inmueble #{0}', {'0': s.inmuebleId}),
                            subtitulo: tr('Enviada el {0}', {'0': fecha(s.fecha)}),
                            precio: s.inmueblePrecio,
                            derecha: Column(mainAxisSize: MainAxisSize.min, children: [
                              EtiquetaEstado(s.estado),
                              if (s.aprobada) ...[
                                const SizedBox(height: 6),
                                Text(tr('Pagar'), style: fuente(tamano: 12, peso: FontWeight.w700, color: C.verde600)),
                              ],
                            ]),
                            onTap: () async {
                              final cambio = await Navigator.push<bool>(context,
                                  MaterialPageRoute(builder: (_) => DetalleSolicitudEstudiante(solicitud: s)));
                              if (cambio == true) await recargar();
                            },
                          );
                        },
                      ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
