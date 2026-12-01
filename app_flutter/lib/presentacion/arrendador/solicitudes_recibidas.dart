import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../widgets/comunes.dart';
import 'detalle_solicitud_arrendador.dart';
import '../../nucleo/i18n.dart';

/// A13 · Solicitudes recibidas en todos los inmuebles del arrendador.
class SolicitudesRecibidasPantalla extends StatefulWidget {
  const SolicitudesRecibidasPantalla({super.key});

  @override
  State<SolicitudesRecibidasPantalla> createState() => _SolicitudesRecibidasPantallaState();
}

class _SolicitudesRecibidasPantallaState extends State<SolicitudesRecibidasPantalla> {
  String _filtro = 'pendiente';

  static const _filtros = {
    'pendiente': 'Pendientes',
    'aprobada': 'Aprobadas',
    'todas': 'Todas',
  };

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioSolicitudes>();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Solicitudes recibidas'))),
      body: CargaAsync<List<Solicitud>>(
        cargar: repo.recibidas,
        constructor: (context, todas, recargar) {
          final lista = _filtro == 'todas' ? todas : todas.where((s) => s.estado == _filtro).toList();
          int contar(String e) => e == 'todas' ? todas.length : todas.where((s) => s.estado == e).length;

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
                        texto: '${tr(f.value)} (${contar(f.key)})',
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
                        SizedBox(height: 40),
                        EstadoVacio(
                          icono: Icons.inbox_outlined,
                          titulo: tr('Sin solicitudes'),
                          mensaje: tr('Cuando un estudiante solicite uno de tus inmuebles, aparecerá aquí.'),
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
                            titulo: s.estudianteNombre ?? tr('Estudiante #{0}', {'0': s.estudianteId}),
                            subtitulo: '${s.inmuebleTitulo ?? tr('Inmueble #{0}', {'0': s.inmuebleId})} · ${fecha(s.fecha)}',
                            derecha: EtiquetaEstado(s.estado),
                            onTap: () async {
                              final cambio = await Navigator.push<bool>(context,
                                  MaterialPageRoute(builder: (_) => DetalleSolicitudArrendador(solicitud: s)));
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
