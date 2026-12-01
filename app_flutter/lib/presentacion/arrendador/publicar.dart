import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../dominio/errores.dart';
import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// A04–A09 · Asistente para publicar un inmueble:
/// Fotos → Datos → Ubicación → Especificaciones → Requisitos → Revisión.
class PublicarPantalla extends StatefulWidget {
  const PublicarPantalla({super.key});

  @override
  State<PublicarPantalla> createState() => _PublicarPantallaState();
}

class _PublicarPantallaState extends State<PublicarPantalla> {
  static const _titulos = ['Fotos', 'Datos básicos', 'Ubicación', 'Especificaciones', 'Requisitos', 'Revisión'];

  final _datos = NuevoInmueble();
  final _pagina = PageController();
  final _formDatos = GlobalKey<FormState>();
  final _formUbicacion = GlobalKey<FormState>();
  int _paso = 0;
  int _versionTextos = 0; // cambia cuando la IA reemplaza título y descripción (recrea el formulario)

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }

  String? _validarPaso() => switch (_paso) {
        0 => _datos.fotos.isEmpty ? tr('Agrega al menos una foto') : null,
        1 => _formDatos.currentState!.validate() ? null : '',
        2 => _formUbicacion.currentState!.validate() ? null : '',
        _ => null,
      };

  void _siguiente() {
    FocusScope.of(context).unfocus();
    final error = _validarPaso();
    if (error != null) {
      if (error.isNotEmpty) mostrarError(context, ErrorApi(error));
      return;
    }
    setState(() => _paso++);
    _pagina.animateToPage(_paso, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  void _atras() {
    FocusScope.of(context).unfocus();
    if (_paso == 0) {
      Navigator.pop(context, false);
      return;
    }
    setState(() => _paso--);
    _pagina.animateToPage(_paso, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _publicar() async {
    try {
      await context.read<RepositorioInmuebles>().publicar(_datos);
      if (!mounted) return;
      mostrarOk(context, tr('¡Inmueble publicado!'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ultimo = _paso == _titulos.length - 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _atras();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: Icon(_paso == 0 ? Icons.close : Icons.arrow_back), onPressed: _atras),
          title: Text(tr(_titulos[_paso])),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(28),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (_paso + 1) / _titulos.length,
                      minHeight: 6,
                      backgroundColor: C.n100,
                      color: C.verde600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${_paso + 1}/${_titulos.length}', style: fuente(tamano: 12, peso: FontWeight.w700, color: C.n600)),
              ]),
            ),
          ),
        ),
        body: PageView(
          controller: _pagina,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _PasoFotos(datos: _datos, alCambiar: () => setState(() {})),
            _PasoDatos(key: ValueKey(_versionTextos), datos: _datos, form: _formDatos),
            _PasoUbicacion(datos: _datos, form: _formUbicacion),
            _PasoEspecificaciones(datos: _datos),
            _PasoRequisitos(datos: _datos),
            _PasoRevision(
              datos: _datos,
              paso: _paso,
              alUsarIA: (s) => setState(() {
                _datos.titulo = s.titulo;
                _datos.descripcion = s.descripcion;
                _versionTextos++;
              }),
            ),
          ],
        ),
        bottomNavigationBar: BarraAccion(
          child: ultimo
              ? BotonCarga(texto: tr('Publicar inmueble'), icono: Icons.check, accion: _publicar)
              : FilledButton(onPressed: _siguiente, child: Text(tr('Continuar'))),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 1 · Fotos (A04)
// ---------------------------------------------------------------------------
class _PasoFotos extends StatefulWidget {
  final NuevoInmueble datos;
  final VoidCallback alCambiar;
  const _PasoFotos({required this.datos, required this.alCambiar});

  @override
  State<_PasoFotos> createState() => _PasoFotosState();
}

class _PasoFotosState extends State<_PasoFotos> {
  static const _espacios = ['habitación', 'baño', 'cocina', 'sala', 'fachada', 'general'];
  String _espacio = 'habitación';
  bool _subiendo = false;

  Future<void> _elegir(ImageSource fuenteImagen) async {
    final repo = context.read<RepositorioInmuebles>();
    try {
      final x = await ImagePicker().pickImage(source: fuenteImagen, maxWidth: 1600, imageQuality: 80);
      if (x == null) return;
      setState(() => _subiendo = true);
      final bytes = await x.readAsBytes();
      final url = await repo.subirFoto(bytes, x.name);
      widget.datos.fotos.add(Foto(url, _espacio));
      widget.alCambiar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  /// Foto de ejemplo de internet: útil en el emulador, que no tiene fotos en la galería.
  void _ejemplo() {
    final semilla = 'ua${Random().nextInt(99999)}';
    widget.datos.fotos.add(Foto('https://picsum.photos/seed/$semilla/800/600', _espacio));
    widget.alCambiar();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final fotos = widget.datos.fotos;
    return ListView(padding: const EdgeInsets.all(24), children: [
      Text(tr('Muestra tu inmueble'), style: fuente(tamano: 20, peso: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(tr('La primera foto será la portada. Elige el espacio antes de agregarla.'),
          style: fuente(tamano: 14, color: C.n600)),
      const SizedBox(height: 16),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in _espacios)
          ChipSel(texto: tr(e), activo: _espacio == e, onTap: () => setState(() => _espacio = e)),
      ]),
      const SizedBox(height: 16),
      if (_subiendo)
        const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
      else
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _elegir(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(tr('Galería')),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _elegir(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(tr('Cámara')),
            ),
          ),
        ]),
      const SizedBox(height: 8),
      TextButton.icon(
        onPressed: _subiendo ? null : _ejemplo,
        icon: const Icon(Icons.auto_awesome_outlined),
        label: Text(tr('Usar una foto de ejemplo')),
      ),
      const SizedBox(height: 16),
      if (fotos.isEmpty)
        AvisoInfo(tr('Aún no has agregado fotos. Necesitas al menos una para publicar.'))
      else
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: fotos.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.1),
          itemBuilder: (_, k) => Stack(fit: StackFit.expand, children: [
            FotoRed(fotos[k].url),
            Positioned(
              left: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xCC1E1E1E), borderRadius: BorderRadius.circular(999)),
                child: Text(k == 0 ? tr('Portada · {0}', {'0': tr(fotos[k].espacio)}) : tr(fotos[k].espacio),
                    style: fuente(tamano: 11, peso: FontWeight.w600, color: C.blanco)),
              ),
            ),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: C.n0, minimumSize: const Size(32, 32)),
                iconSize: 18,
                onPressed: () {
                  fotos.removeAt(k);
                  widget.alCambiar();
                  setState(() {});
                },
                icon: Icon(Icons.close, color: C.n900),
              ),
            ),
          ]),
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Paso 2 · Datos básicos (A05)
// ---------------------------------------------------------------------------
class _PasoDatos extends StatefulWidget {
  final NuevoInmueble datos;
  final GlobalKey<FormState> form;
  const _PasoDatos({super.key, required this.datos, required this.form});

  @override
  State<_PasoDatos> createState() => _PasoDatosState();
}

class _PasoDatosState extends State<_PasoDatos> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true; // conserva el formulario al pasar de página

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final d = widget.datos;
    return Form(
      key: widget.form,
      child: ListView(padding: const EdgeInsets.all(24), children: [
        Text(tr('Tipo de inmueble'), style: fuente(tamano: 14, peso: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in tiposInmueble.entries)
            ChipSel(texto: tr(t.value), activo: d.tipo == t.key, onTap: () => setState(() => d.tipo = t.key)),
        ]),
        const SizedBox(height: 20),
        TextFormField(
          initialValue: d.titulo,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 160,
          decoration: InputDecoration(labelText: tr('Título'), hintText: tr('Ej. Habitación amoblada cerca a la U')),
          onChanged: (v) => d.titulo = v.trim(),
          validator: (v) => (v == null || v.trim().length < 3) ? tr('Mínimo 3 caracteres') : null,
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: d.precio == 0 ? '' : '${d.precio}',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: tr('Precio mensual (COP)'), prefixText: '\$ '),
          onChanged: (v) => d.precio = int.tryParse(v) ?? 0,
          validator: (v) => ((int.tryParse(v ?? '') ?? 0) <= 0) ? tr('Escribe un precio mayor a 0') : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          initialValue: d.descripcion,
          textCapitalization: TextCapitalization.sentences,
          minLines: 4,
          maxLines: 8,
          decoration: InputDecoration(
            labelText: tr('Descripción'),
            alignLabelWithHint: true,
            hintText: tr('Cuenta cómo es el espacio, el ambiente y qué está cerca.'),
          ),
          onChanged: (v) => d.descripcion = v.trim(),
        ),
        const SizedBox(height: 6),
        Text(tr('¿No sabes qué escribir? En el último paso la IA te lo redacta.'),
            style: fuente(tamano: 12, color: C.n600)),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 3 · Ubicación (A06) — con mapa OpenStreetMap para marcar el pin.
// ---------------------------------------------------------------------------
class _PasoUbicacion extends StatefulWidget {
  final NuevoInmueble datos;
  final GlobalKey<FormState> form;
  const _PasoUbicacion({required this.datos, required this.form});

  @override
  State<_PasoUbicacion> createState() => _PasoUbicacionState();
}

class _PasoUbicacionState extends State<_PasoUbicacion> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  /// Centro de Bogotá por defecto.
  static const _bogota = LatLng(4.6097, -74.0817);

  LatLng? get _pin {
    final d = widget.datos;
    return (d.latitud != null && d.longitud != null) ? LatLng(d.latitud!, d.longitud!) : null;
  }

  void _ponerPin(LatLng punto) {
    widget.datos.latitud = punto.latitude;
    widget.datos.longitud = punto.longitude;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final d = widget.datos;
    final pin = _pin;
    return Form(
      key: widget.form,
      child: ListView(padding: const EdgeInsets.all(24), children: [
        Text(tr('¿Dónde queda?'), style: fuente(tamano: 20, peso: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(tr('Marca la ubicación en el mapa para que los estudiantes vean el punto exacto.'),
            style: fuente(tamano: 14, color: C.n600)),
        const SizedBox(height: 20),
        TextFormField(
          initialValue: d.barrio,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: tr('Barrio'), prefixIcon: Icon(Icons.place_outlined)),
          onChanged: (v) => d.barrio = v.trim(),
          validator: (v) => (v == null || v.trim().length < 2) ? tr('Escribe el barrio') : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          initialValue: d.direccion,
          decoration: InputDecoration(labelText: tr('Dirección'), hintText: tr('Ej. Cra. 7 #45-12'), prefixIcon: Icon(Icons.signpost_outlined)),
          onChanged: (v) => d.direccion = v.trim(),
          validator: (v) => (v == null || v.trim().length < 3) ? tr('Escribe la dirección') : null,
        ),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 250,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: pin ?? _bogota,
                initialZoom: 14,
                onTap: (_, punto) => _ponerPin(punto),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'co.uniarrienda.app',
                ),
                if (pin != null)
                  MarkerLayer(markers: [
                    Marker(
                      point: pin,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.location_pin, size: 40, color: Color(0xFFD32F2F)),
                    ),
                  ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          pin != null
              ? '📍 ${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}'
              : tr('Toca el mapa para marcar la ubicación. Puedes volver a tocar para moverlo.'),
          style: fuente(tamano: 12, color: C.n600),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Paso 4 · Especificaciones (A07)
// ---------------------------------------------------------------------------
class _PasoEspecificaciones extends StatefulWidget {
  final NuevoInmueble datos;
  const _PasoEspecificaciones({required this.datos});

  @override
  State<_PasoEspecificaciones> createState() => _PasoEspecificacionesState();
}

class _PasoEspecificacionesState extends State<_PasoEspecificaciones> {
  Widget _contador(String texto, IconData icono, int valor, void Function(int) cambiar) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(icono, color: C.verde500),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: fuente(tamano: 15, peso: FontWeight.w600))),
          IconButton.outlined(
            onPressed: valor > 0 ? () => setState(() => cambiar(valor - 1)) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 36,
            child: Text('$valor', textAlign: TextAlign.center, style: fuente(tamano: 17, peso: FontWeight.w800)),
          ),
          IconButton.outlined(
            onPressed: valor < 20 ? () => setState(() => cambiar(valor + 1)) : null,
            icon: const Icon(Icons.add),
          ),
        ]),
      );

  Widget _interruptor(String texto, IconData icono, bool valor, void Function(bool) cambiar) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(icono, color: C.verde500),
        title: Text(texto, style: fuente(tamano: 15)),
        value: valor,
        onChanged: (v) => setState(() => cambiar(v)),
      );

  @override
  Widget build(BuildContext context) {
    final e = widget.datos.especificaciones;
    return ListView(padding: const EdgeInsets.all(24), children: [
      _contador(tr('Habitaciones'), Icons.bed_outlined, e.habitaciones, (v) => e.habitaciones = v),
      _contador(tr('Baños'), Icons.bathtub_outlined, e.banos, (v) => e.banos = v),
      const SizedBox(height: 12),
      const Divider(),
      const SizedBox(height: 8),
      _interruptor(tr('Cocina'), Icons.kitchen_outlined, e.cocina, (v) => e.cocina = v),
      _interruptor(tr('Wifi'), Icons.wifi, e.wifi, (v) => e.wifi = v),
      _interruptor(tr('Parqueadero'), Icons.local_parking_outlined, e.estacionamiento, (v) => e.estacionamiento = v),
      _interruptor(tr('Acepta mascotas'), Icons.pets_outlined, e.mascotas, (v) => e.mascotas = v),
      _interruptor(tr('Servicios incluidos'), Icons.bolt_outlined, e.serviciosIncluidos, (v) => e.serviciosIncluidos = v),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Paso 5 · Requisitos (A08)
// ---------------------------------------------------------------------------
class _PasoRequisitos extends StatefulWidget {
  final NuevoInmueble datos;
  const _PasoRequisitos({required this.datos});

  @override
  State<_PasoRequisitos> createState() => _PasoRequisitosState();
}

class _PasoRequisitosState extends State<_PasoRequisitos> {
  static const _sugeridos = [
    'Carné estudiantil vigente',
    'Codeudor',
    'Depósito de un mes',
    'Contrato mínimo de 6 meses',
    'No fumar',
  ];
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _agregar(String r) {
    final limpio = r.trim();
    if (limpio.isEmpty || widget.datos.requisitos.contains(limpio)) return;
    setState(() => widget.datos.requisitos.add(limpio));
    _texto.clear();
  }

  @override
  Widget build(BuildContext context) {
    final reqs = widget.datos.requisitos;
    return ListView(padding: const EdgeInsets.all(24), children: [
      Text(tr('¿Qué le pides al estudiante?'), style: fuente(tamano: 20, peso: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(tr('Es opcional. El estudiante deberá confirmar que los cumple al solicitar.'),
          style: fuente(tamano: 14, color: C.n600)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _texto,
            textCapitalization: TextCapitalization.sentences,
            onSubmitted: _agregar,
            decoration: InputDecoration(hintText: tr('Escribe un requisito')),
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filled(
          onPressed: () => _agregar(_texto.text),
          style: IconButton.styleFrom(
            backgroundColor: C.verde600,
            minimumSize: const Size(52, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          icon: const Icon(Icons.add, color: C.blanco),
        ),
      ]),
      const SizedBox(height: 16),
      Text(tr('Sugerencias'), style: fuente(tamano: 13, peso: FontWeight.w700, color: C.n600)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in _sugeridos.map(tr).where((s) => !reqs.contains(s)))
          ChipSel(texto: s, activo: false, icono: Icons.add, onTap: () => _agregar(s)),
      ]),
      const SizedBox(height: 20),
      for (var k = 0; k < reqs.length; k++)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(color: C.verde50, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.check_circle, size: 18, color: C.verde600),
            const SizedBox(width: 10),
            Expanded(child: Text(reqs[k], style: fuente(tamano: 14, peso: FontWeight.w600, color: C.verde700))),
            IconButton(
              onPressed: () => setState(() => reqs.removeAt(k)),
              icon: Icon(Icons.close, size: 18, color: C.verde700),
            ),
          ]),
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Paso 6 · Revisión (A09)
// ---------------------------------------------------------------------------
class _PasoRevision extends StatelessWidget {
  final NuevoInmueble datos;
  final int paso; // se recibe para que se reconstruya al llegar a este paso
  final ValueChanged<DescripcionIA> alUsarIA;
  const _PasoRevision({required this.datos, required this.paso, required this.alUsarIA});

  @override
  Widget build(BuildContext context) {
    final d = datos;
    final e = d.especificaciones;
    final extras = [
      if (e.cocina) tr('Cocina'),
      if (e.wifi) tr('Wifi'),
      if (e.estacionamiento) tr('Parqueadero'),
      if (e.mascotas) tr('Mascotas'),
      if (e.serviciosIncluidos) tr('Servicios incluidos'),
    ];
    return ListView(padding: const EdgeInsets.all(24), children: [
      FotoRed(d.fotos.isEmpty ? null : d.fotos.first.url, alto: 180, ancho: double.infinity, radio: 16),
      const SizedBox(height: 16),
      Text(d.titulo.isEmpty ? tr('Sin título') : d.titulo, style: fuente(tamano: 20, peso: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('${d.barrio} · ${d.direccion}', style: fuente(tamano: 14, color: C.n600)),
      const SizedBox(height: 10),
      Text(d.descripcion.isEmpty ? tr('Sin descripción') : d.descripcion, style: fuente(tamano: 14, alto: 1.45)),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          FilaDato(tr('Tipo'), tipoInmueble(d.tipo)),
          const Divider(),
          FilaDato(tr('Fotos'), '${d.fotos.length}'),
          const Divider(),
          FilaDato(tr('Habitaciones / baños'), '${e.habitaciones} / ${e.banos}'),
          const Divider(),
          FilaDato(tr('Incluye'), extras.isEmpty ? '—' : extras.join(', ')),
          const Divider(),
          FilaDato(tr('Requisitos'), d.requisitos.isEmpty ? tr('Ninguno') : '${d.requisitos.length}'),
          const Divider(),
          FilaDato(tr('Precio mensual'), pesos(d.precio), resaltar: true),
        ]),
      ),
      const SizedBox(height: 16),
      AvisoInfo.exito(tr('Al publicar, el inmueble quedará disponible y visible para los estudiantes.')),
      const SizedBox(height: 16),
      _AsistenteDescripcion(datos: d, alUsar: alUsarIA),
    ]);
  }
}

/// Opción B de IA: redacta título y descripción con los datos ya llenados. El arrendador decide si la usa.
class _AsistenteDescripcion extends StatefulWidget {
  final NuevoInmueble datos;
  final ValueChanged<DescripcionIA> alUsar;
  const _AsistenteDescripcion({required this.datos, required this.alUsar});

  @override
  State<_AsistenteDescripcion> createState() => _AsistenteDescripcionState();
}

class _AsistenteDescripcionState extends State<_AsistenteDescripcion> {
  final _notas = TextEditingController();
  DescripcionIA? _sugerencia;

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  Future<void> _generar() async {
    FocusScope.of(context).unfocus();
    try {
      final s = await context.read<AsistenteIA>().redactarDescripcion(widget.datos, _notas.text);
      if (mounted) setState(() => _sugerencia = s);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _sugerencia;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: C.azul50, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.auto_awesome, color: C.azul700, size: 20),
          const SizedBox(width: 8),
          Text(tr('Mejora tu anuncio con IA'), style: fuente(tamano: 15, peso: FontWeight.w800, color: C.azul700)),
        ]),
        const SizedBox(height: 6),
        Text(tr('Escribe lo que quieras destacar y la IA redacta el título y la descripción. Tú decides si la usas.'),
            style: fuente(tamano: 13, color: C.n600, alto: 1.4)),
        const SizedBox(height: 12),
        TextField(
          controller: _notas,
          maxLength: 1000,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: tr('Ej. queda a 5 minutos de la Javeriana y tiene muy buena luz'),
            filled: true,
            fillColor: C.n0,
          ),
        ),
        BotonCarga(
          texto: s == null ? tr('Generar título y descripción') : tr('Generar otra versión'),
          icono: Icons.auto_awesome,
          secundario: true,
          accion: _generar,
        ),
        if (s != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: C.n0, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.titulo, style: fuente(tamano: 15, peso: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(s.descripcion, style: fuente(tamano: 14, alto: 1.45)),
              const SizedBox(height: 8),
              Text(s.fuente == 'gemini' ? tr('Generado con Gemini') : tr('Generado con plantillas locales (sin clave de Gemini)'),
                  style: fuente(tamano: 12, color: C.n600)),
              const SizedBox(height: 10),
              Row(children: [
                FilledButton(
                  onPressed: () {
                    widget.alUsar(s);
                    setState(() => _sugerencia = null);
                    mostrarOk(context, tr('Listo, se usó la sugerencia. Puedes editarla en «Datos básicos».'));
                  },
                  child: Text(tr('Usar esta versión')),
                ),
                const SizedBox(width: 8),
                TextButton(onPressed: () => setState(() => _sugerencia = null), child: Text(tr('Descartar'))),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }
}
