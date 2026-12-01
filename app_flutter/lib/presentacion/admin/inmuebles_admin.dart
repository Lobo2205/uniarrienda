import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos_admin.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../comun/detalle_inmueble.dart';
import '../widgets/comunes.dart';
import 'comunes_admin.dart';
import '../../nucleo/i18n.dart';

/// AD03 · Inmuebles: todas las publicaciones, con suspender/reactivar y eliminar.
class InmueblesAdmin extends StatefulWidget {
  final String? estadoInicial;
  const InmueblesAdmin({super.key, this.estadoInicial});

  @override
  State<InmueblesAdmin> createState() => _InmueblesAdminState();
}

class _InmueblesAdminState extends State<InmueblesAdmin> {
  static const _estados = <(String?, String)>[
    (null, 'Todos'),
    ('publicado', 'Publicados'),
    ('suspendido', 'Suspendidos'),
  ];

  late String? _estado = widget.estadoInicial;
  String _texto = '';
  int _version = 0;

  void _recargar() => setState(() => _version++);

  Future<void> _suspender(InmuebleAdmin i, bool suspendido) async {
    if (suspendido) {
      final si = await confirmar(context,
          titulo: tr('Suspender publicación'),
          mensaje: tr('"{0}" dejará de aparecer en la búsqueda y se rechazarán sus solicitudes pendientes. '
              'El arrendador no podrá reactivarla; solo un administrador.', {'0': i.titulo}),
          si: tr('Suspender'),
          peligro: true);
      if (!si || !mounted) return;
    }
    try {
      await context.read<RepositorioAdmin>().suspenderInmueble(i.id, suspendido);
      if (!mounted) return;
      mostrarOk(context, suspendido ? tr('Publicación suspendida') : tr('Publicación reactivada'));
      _recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _eliminar(InmuebleAdmin i) async {
    final si = await confirmar(context,
        titulo: tr('Eliminar inmueble'),
        mensaje: tr('"{0}" de {1} se eliminará y se rechazarán sus solicitudes pendientes. '
            'No se puede eliminar si tiene una reserva activa o confirmada.', {'0': i.titulo, '1': i.arrendadorNombre}),
        si: tr('Eliminar'),
        peligro: true);
    if (!si || !mounted) return;
    try {
      await context.read<RepositorioAdmin>().eliminarInmueble(i.id);
      if (!mounted) return;
      mostrarOk(context, tr('Inmueble eliminado'));
      _recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioAdmin>();
    return SafeArea(
      child: Column(children: [
        EncabezadoAdmin(tr('Inmuebles'), tr('Todas las publicaciones')),
        BuscadorAdmin(pista: tr('Buscar por título o barrio'), alBuscar: (v) => setState(() => _texto = v)),
        FiltrosAdmin<String?>(opciones: _estados, actual: _estado, alElegir: (e) => setState(() => _estado = e)),
        Expanded(
          child: CargaPaginada<InmuebleAdmin>(
            key: ValueKey('$_estado|$_texto|$_version'),
            cargar: (desde) => repo.inmuebles(estado: _estado, texto: _texto, desde: desde),
            constructor: (context, lista, total, recargar, pie) {
              if (lista.isEmpty) {
                return EstadoVacio(
                    icono: Icons.apartment_outlined, titulo: tr('Sin resultados'), mensaje: tr('No hay inmuebles con esos filtros.'));
              }
              return RefreshIndicator(
                onRefresh: recargar,
                child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
                  for (final i in lista)
                    TarjetaAdmin(
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => DetalleInmueblePantalla(idInmueble: i.id))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          FotoRed(i.foto, alto: 64, ancho: 64, radio: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(i.titulo,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: fuente(tamano: 15, peso: FontWeight.w700)),
                              LineaAdmin(Icons.place_outlined, '${tipoInmueble(i.tipo)} · ${i.barrio}'),
                              LineaAdmin(Icons.person_outline, i.arrendadorNombre),
                              const SizedBox(height: 4),
                              Text(tr('{0} /mes', {'0': pesos(i.precio)}),
                                  style: fuente(tamano: 14, peso: FontWeight.w700, color: C.verde700)),
                            ]),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 6),
                        Row(children: [
                          EtiquetaEstado(i.estado),
                          if (!i.suspendido && !i.disponible) ...[
                            const SizedBox(width: 6),
                            Text(tr('No disponible'), style: fuente(tamano: 12, color: C.n600)),
                          ],
                          const Spacer(),
                          if (i.suspendido)
                            TextButton.icon(
                              onPressed: () => _suspender(i, false),
                              icon: const Icon(Icons.refresh, size: 18),
                              label: Text(tr('Reactivar')),
                            )
                          else
                            TextButton.icon(
                              onPressed: () => _suspender(i, true),
                              icon: Icon(Icons.block, size: 18, color: C.rojo700),
                              label: Text(tr('Suspender'), style: fuente(tamano: 14, peso: FontWeight.w600, color: C.rojo700)),
                            ),
                          IconButton(
                            tooltip: tr('Eliminar'),
                            onPressed: () => _eliminar(i),
                            icon: Icon(Icons.delete_outline, color: C.rojo700),
                          ),
                        ]),
                      ]),
                    ),
                  pie,
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}
