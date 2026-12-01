import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/errores.dart';
import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../estudiante/solicitar.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// E04–E08 · Detalle del inmueble: galería, especificaciones, requisitos, mapa y anfitrión.
/// El estudiante ve el botón "Solicitar"; el arrendador lo ve como vista previa.
class DetalleInmueblePantalla extends StatelessWidget {
  final int idInmueble;
  const DetalleInmueblePantalla({super.key, required this.idInmueble});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioInmuebles>();
    return Scaffold(
      body: CargaAsync<Inmueble>(
        cargar: () => repo.detalle(idInmueble),
        constructor: (context, i, _) => _Contenido(inmueble: i),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  final Inmueble inmueble;
  const _Contenido({required this.inmueble});

  Future<void> _abrir(BuildContext context, Uri uri) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) mostrarError(context, ErrorApi(tr('No hay una app para abrir {0}', {'0': uri})));
  }

  @override
  Widget build(BuildContext context) {
    final i = inmueble;
    final e = i.especificaciones;
    final esEstudiante = context.read<Sesion>().usuario?.esEstudiante ?? false;

    final servicios = <(IconData, String, bool)>[
      (Icons.kitchen_outlined, tr('Cocina'), e.cocina),
      (Icons.wifi, tr('Wifi'), e.wifi),
      (Icons.local_parking_outlined, tr('Parqueadero'), e.estacionamiento),
      (Icons.pets_outlined, tr('Mascotas'), e.mascotas),
      (Icons.bolt_outlined, tr('Servicios incluidos'), e.serviciosIncluidos),
    ];

    return Column(children: [
      Expanded(
        child: CustomScrollView(slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: C.n0,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: C.n0,
                child: IconButton(
                  icon: Icon(Icons.arrow_back, color: C.n900, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(background: _Galeria(fotos: i.fotos)),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            sliver: SliverList.list(children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                _Etiqueta(tipoInmueble(i.tipo)),
                if (!i.disponible) _Etiqueta(tr('No disponible'), fondo: C.rojo50, color: C.rojo700),
              ]),
              const SizedBox(height: 10),
              Text(i.titulo, style: fuente(tamano: 22, peso: FontWeight.w800, alto: 1.25)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.place_outlined, size: 18, color: C.verde500),
                const SizedBox(width: 4),
                Expanded(child: Text('${i.barrio} · ${i.direccion}', style: fuente(tamano: 14, color: C.n600))),
              ]),
              const SizedBox(height: 14),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(pesos(i.precio), style: fuente(tamano: 26, peso: FontWeight.w800, color: C.verde700)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(' /mes', style: fuente(tamano: 14, color: C.n600)),
                ),
              ]),
              if (!i.disponible) ...[
                const SizedBox(height: 12),
                AvisoInfo.alerta(tr('Este inmueble no está disponible en este momento.')),
              ],
              const SizedBox(height: 22),
              Row(children: [
                _Caja(Icons.bed_outlined, '${e.habitaciones}', e.habitaciones == 1 ? tr('Habitación') : tr('Habitaciones')),
                const SizedBox(width: 12),
                _Caja(Icons.bathtub_outlined, '${e.banos}', e.banos == 1 ? tr('Baño') : tr('Baños')),
              ]),
              const SizedBox(height: 24),
              TituloSeccion(tr('Descripción')),
              Text(i.descripcion.isEmpty ? tr('Sin descripción.') : i.descripcion,
                  style: fuente(tamano: 14, color: C.n600, alto: 1.5)),
              const SizedBox(height: 24),
              TituloSeccion(tr('Qué incluye')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (icono, texto, si) in servicios)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: si ? C.verde50 : C.n50,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(si ? icono : Icons.block, size: 16, color: si ? C.verde700 : C.n400),
                      const SizedBox(width: 6),
                      Text(texto,
                          style: fuente(
                              tamano: 13,
                              peso: FontWeight.w600,
                              color: si ? C.verde700 : C.n400)),
                    ]),
                  ),
              ]),
              const SizedBox(height: 24),
              TituloSeccion(tr('Requisitos')),
              if (i.requisitos.isEmpty)
                Text(tr('El arrendador no indicó requisitos.'), style: fuente(tamano: 14, color: C.n600))
              else
                for (final r in i.requisitos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.check_circle, size: 18, color: C.verde500),
                      const SizedBox(width: 8),
                      Expanded(child: Text(r, style: fuente(tamano: 14))),
                    ]),
                  ),
              const SizedBox(height: 24),
              TituloSeccion(tr('Ubicación')),
              if (i.latitud != null && i.longitud != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 200,
                    child: AbsorbPointer(
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(i.latitud!, i.longitud!),
                          initialZoom: 15,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'co.uniarrienda.app',
                          ),
                          MarkerLayer(markers: [
                            Marker(
                              point: LatLng(i.latitud!, i.longitud!),
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.location_pin, size: 40, color: Color(0xFFD32F2F)),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _abrir(
                    context,
                    Uri.https('www.google.com', '/maps/search/', {
                      'api': '1',
                      'query': '${i.latitud},${i.longitud}',
                    }),
                  ),
                  child: Row(children: [
                    Icon(Icons.open_in_new, size: 16, color: C.n600),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(tr('Abrir en Google Maps · {0}, {1}', {'0': i.direccion, '1': i.barrio}),
                          style: fuente(tamano: 13, color: C.n600)),
                    ),
                  ]),
                ),
              ] else
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _abrir(
                    context,
                    Uri.https('www.google.com', '/maps/search/', {
                      'api': '1',
                      'query': '${i.direccion}, ${i.barrio}, Bogotá',
                    }),
                  ),
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: C.verde50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: C.n100),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.map_outlined, size: 36, color: C.verde600),
                      const SizedBox(height: 6),
                      Text(tr('Ver en el mapa'), style: fuente(tamano: 14, peso: FontWeight.w700, color: C.verde700)),
                      Text(i.barrio, style: fuente(tamano: 12, color: C.n600)),
                    ]),
                  ),
                ),
              if (i.anfitrion != null) ...[
                const SizedBox(height: 24),
                TituloSeccion(tr('Anfitrión')),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: C.verde50,
                      child: Text(iniciales(i.anfitrion!.nombre),
                          style: fuente(tamano: 16, peso: FontWeight.w800, color: C.verde700)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(i.anfitrion!.nombre, style: fuente(tamano: 15, peso: FontWeight.w700)),
                        Text(tr('Arrendador'), style: fuente(tamano: 13, color: C.n600)),
                      ]),
                    ),
                    if (esEstudiante && i.anfitrion!.telefono.isNotEmpty)
                      IconButton.filledTonal(
                        onPressed: () => _abrir(context, Uri(scheme: 'tel', path: i.anfitrion!.telefono)),
                        icon: Icon(Icons.phone_outlined, color: C.verde700),
                        style: IconButton.styleFrom(backgroundColor: C.verde50),
                      ),
                  ]),
                ),
              ],
            ]),
          ),
        ]),
      ),
      if (esEstudiante)
        BarraAccion(
          child: Row(children: [
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(pesos(i.precio), style: fuente(tamano: 18, peso: FontWeight.w800, color: C.verde700)),
                Text(tr('por mes'), style: fuente(tamano: 12, color: C.n600)),
              ]),
            ),
            SizedBox(
              width: 180,
              child: FilledButton(
                onPressed: i.disponible
                    ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => SolicitarPantalla(inmueble: i)))
                    : null,
                child: Text(tr('Solicitar')),
              ),
            ),
          ]),
        ),
    ]);
  }
}

class _Galeria extends StatefulWidget {
  final List<Foto> fotos;
  const _Galeria({required this.fotos});

  @override
  State<_Galeria> createState() => _GaleriaState();
}

class _GaleriaState extends State<_Galeria> {
  int _actual = 0;

  @override
  Widget build(BuildContext context) {
    final fotos = widget.fotos;
    if (fotos.isEmpty) return const FotoRed(null, radio: 0);
    return Stack(fit: StackFit.expand, children: [
      PageView.builder(
        itemCount: fotos.length,
        onPageChanged: (k) => setState(() => _actual = k),
        itemBuilder: (_, k) => FotoRed(fotos[k].url, radio: 0),
      ),
      Positioned(
        right: 16,
        bottom: 16,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: const Color(0x991E1E1E), borderRadius: BorderRadius.circular(999)),
          child: Text('${_actual + 1}/${fotos.length} · ${tr(fotos[_actual].espacio)}',
              style: fuente(tamano: 12, peso: FontWeight.w600, color: C.blanco)),
        ),
      ),
    ]);
  }
}

class _Etiqueta extends StatelessWidget {
  final String texto;
  final Color? fondo; // null = verde (los colores dependen del tema, por eso se resuelven en build)
  final Color? color;
  const _Etiqueta(this.texto, {this.fondo, this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: fondo ?? C.verde50, borderRadius: BorderRadius.circular(999)),
        child: Text(texto, style: fuente(tamano: 12, peso: FontWeight.w700, color: color ?? C.verde700)),
      );
}

class _Caja extends StatelessWidget {
  final IconData icono;
  final String valor;
  final String etiqueta;
  const _Caja(this.icono, this.valor, this.etiqueta);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Icon(icono, color: C.verde500),
            const SizedBox(width: 10),
            Text(valor, style: fuente(tamano: 18, peso: FontWeight.w800)),
            const SizedBox(width: 6),
            Expanded(child: Text(etiqueta, style: fuente(tamano: 13, color: C.n600))),
          ]),
        ),
      );
}
