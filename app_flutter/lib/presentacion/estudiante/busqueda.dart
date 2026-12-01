import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../comun/detalle_inmueble.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// E02–E03 · Búsqueda con texto y filtros (tipo, precio, barrio, wifi, mascotas).
class BusquedaPantalla extends StatefulWidget {
  final Filtros filtrosIniciales;
  const BusquedaPantalla({super.key, required this.filtrosIniciales});

  @override
  State<BusquedaPantalla> createState() => _BusquedaPantallaState();
}

class _BusquedaPantallaState extends State<BusquedaPantalla> {
  late Filtros _f;
  late final TextEditingController _texto;
  Timer? _espera;
  Pagina<Inmueble>? _resultados;
  Object? _error;
  bool _cargandoMas = false;
  int _consulta = 0; // evita que una respuesta vieja pise una más nueva

  @override
  void initState() {
    super.initState();
    _f = widget.filtrosIniciales.copia();
    _texto = TextEditingController(text: _f.texto);
    _buscar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _texto.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    final n = ++_consulta;
    setState(() => _error = null);
    try {
      final r = await context.read<RepositorioInmuebles>().buscar(_f);
      if (mounted && n == _consulta) setState(() => _resultados = r);
    } catch (e) {
      if (mounted && n == _consulta) setState(() => _error = e);
    }
  }

  /// Paginación: trae la página siguiente y la agrega al final.
  Future<void> _verMas() async {
    final actual = _resultados;
    if (actual == null || _cargandoMas) return;
    final n = _consulta;
    setState(() => _cargandoMas = true);
    try {
      final sig = await context.read<RepositorioInmuebles>().buscar(_f, desde: actual.elementos.length);
      if (mounted && n == _consulta) {
        setState(() => _resultados = Pagina([...actual.elementos, ...sig.elementos], sig.total));
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _cargandoMas = false);
    }
  }

  void _alEscribir(String v) {
    setState(() => _f.texto = v); // también refresca el botón de borrar
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), _buscar);
  }

  Future<void> _abrirFiltros() async {
    final nuevos = await showModalBottomSheet<Filtros>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.n0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _HojaFiltros(inicial: _f.copia()),
    );
    if (nuevos != null) {
      setState(() => _f = nuevos..texto = _texto.text);
      _buscar();
    }
  }

  /// Opción A de IA: la persona escribe lo que busca y el backend lo convierte en filtros.
  Future<void> _abrirIA() async {
    final r = await showModalBottomSheet<BusquedaIA>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.n0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _HojaIA(),
    );
    if (r == null || !mounted) return;
    _texto.text = r.filtros.texto;
    setState(() => _f = r.filtros);
    _buscar();
    mostrarOk(context, tr('Apliqué los filtros que entendí {0}', {'0': r.fuente == 'gemini' ? '(Gemini)' : tr('(intérprete local)')}));
  }

  @override
  Widget build(BuildContext context) {
    final activos = _f.activos;
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _texto,
                onChanged: _alEscribir,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _buscar(),
                decoration: InputDecoration(
                  hintText: tr('Barrio, título o descripción'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _texto.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _texto.clear();
                            _alEscribir('');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.outlined(
              tooltip: tr('Buscar con IA'),
              onPressed: _abrirIA,
              style: IconButton.styleFrom(
                minimumSize: const Size(52, 52),
                side: const BorderSide(color: C.verde600),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.auto_awesome, color: C.verde600),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: activos > 0,
              label: Text('$activos'),
              backgroundColor: C.amarillo,
              textColor: C.n900,
              child: IconButton.filled(
                onPressed: _abrirFiltros,
                style: IconButton.styleFrom(
                  backgroundColor: C.verde600,
                  minimumSize: const Size(52, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.tune, color: C.blanco),
              ),
            ),
          ]),
        ),
        if (activos > 0)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              children: [
                if (_f.tipo != null) _quitable(tipoInmueble(_f.tipo!), () => _f.tipo = null),
                if (_f.precioMin != null) _quitable(tr('Desde {0}', {'0': pesos(_f.precioMin!)}), () => _f.precioMin = null),
                if (_f.precioMax != null) _quitable(tr('Hasta {0}', {'0': pesos(_f.precioMax!)}), () => _f.precioMax = null),
                if ((_f.barrio ?? '').isNotEmpty) _quitable(_f.barrio!, () => _f.barrio = null),
                if (_f.wifi) _quitable(tr('Wifi'), () => _f.wifi = false),
                if (_f.mascotas) _quitable(tr('Mascotas'), () => _f.mascotas = false),
              ],
            ),
          ),
        Expanded(child: _lista()),
      ]),
    );
  }

  Widget _quitable(String texto, VoidCallback quitar) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: InputChip(
          label: Text(texto, style: fuente(tamano: 12, peso: FontWeight.w600, color: C.verde700)),
          backgroundColor: C.verde50,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          deleteIconColor: C.verde700,
          onDeleted: () {
            setState(quitar);
            _buscar();
          },
        ),
      );

  Widget _lista() {
    final r = _resultados;
    if (r == null && _error != null) return VistaError(mensaje: textoError(_error!), alReintentar: _buscar);
    if (r == null) return const Center(child: CircularProgressIndicator());
    if (r.elementos.isEmpty) {
      return EstadoVacio(
        icono: Icons.search_off,
        titulo: tr('Sin resultados'),
        mensaje: tr('Prueba con otro barrio o quita algunos filtros.'),
        textoAccion: tr('Limpiar filtros'),
        accion: () {
          _texto.clear();
          setState(() => _f = Filtros());
          _buscar();
        },
      );
    }
    return RefreshIndicator(
      onRefresh: _buscar,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        itemCount: r.elementos.length + 2,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, k) {
          if (k == 0) {
            return Text(r.total == 1 ? tr('1 resultado') : tr('{0} resultados', {'0': r.total}),
                style: fuente(tamano: 13, peso: FontWeight.w600, color: C.n600));
          }
          if (k == r.elementos.length + 1) {
            return Column(children: [
              Text(tr('Mostrando {0} de {1}', {'0': r.elementos.length, '1': r.total}), style: fuente(tamano: 13, color: C.n600)),
              if (r.hayMas) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _cargandoMas ? null : _verMas,
                  child: Text(_cargandoMas ? tr('Cargando…') : tr('Ver más')),
                ),
              ],
            ]);
          }
          final i = r.elementos[k - 1];
          return TarjetaInmueble(
            inmueble: i,
            onTap: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => DetalleInmueblePantalla(idInmueble: i.id))),
          );
        },
      ),
    );
  }
}

/// E03 · Hoja inferior de filtros.
class _HojaFiltros extends StatefulWidget {
  final Filtros inicial;
  const _HojaFiltros({required this.inicial});

  @override
  State<_HojaFiltros> createState() => _HojaFiltrosState();
}

class _HojaFiltrosState extends State<_HojaFiltros> {
  late Filtros _f;
  late final TextEditingController _min;
  late final TextEditingController _max;
  late final TextEditingController _barrio;

  @override
  void initState() {
    super.initState();
    _f = widget.inicial;
    _min = TextEditingController(text: _f.precioMin?.toString() ?? '');
    _max = TextEditingController(text: _f.precioMax?.toString() ?? '');
    _barrio = TextEditingController(text: _f.barrio ?? '');
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _barrio.dispose();
    super.dispose();
  }

  void _aplicar() {
    _f.precioMin = int.tryParse(_min.text);
    _f.precioMax = int.tryParse(_max.text);
    _f.barrio = _barrio.text.trim().isEmpty ? null : _barrio.text.trim();
    Navigator.pop(context, _f);
  }

  @override
  Widget build(BuildContext context) {
    final soloNumeros = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: C.n200, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Text(tr('Filtros'), style: fuente(tamano: 20, peso: FontWeight.w800))),
              TextButton(
                onPressed: () => setState(() {
                  _f = Filtros(texto: _f.texto);
                  _min.clear();
                  _max.clear();
                  _barrio.clear();
                }),
                child: Text(tr('Limpiar')),
              ),
            ]),
            const SizedBox(height: 16),
            Text(tr('Tipo de inmueble'), style: fuente(tamano: 14, peso: FontWeight.w700)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in tiposInmueble.entries)
                ChipSel(
                  texto: tr(t.value),
                  activo: _f.tipo == t.key,
                  onTap: () => setState(() => _f.tipo = _f.tipo == t.key ? null : t.key),
                ),
            ]),
            const SizedBox(height: 20),
            Text(tr('Precio mensual (COP)'), style: fuente(tamano: 14, peso: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _min,
                  keyboardType: TextInputType.number,
                  inputFormatters: soloNumeros,
                  decoration: InputDecoration(labelText: tr('Mínimo'), prefixText: '\$ '),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _max,
                  keyboardType: TextInputType.number,
                  inputFormatters: soloNumeros,
                  decoration: InputDecoration(labelText: tr('Máximo'), prefixText: '\$ '),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            Text(tr('Barrio'), style: fuente(tamano: 14, peso: FontWeight.w700)),
            const SizedBox(height: 10),
            TextField(
              controller: _barrio,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(hintText: tr('Ej. Chapinero'), prefixIcon: Icon(Icons.place_outlined)),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Con wifi'), style: fuente(tamano: 15)),
              secondary: const Icon(Icons.wifi, color: C.verde500),
              value: _f.wifi,
              onChanged: (v) => setState(() => _f.wifi = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Acepta mascotas'), style: fuente(tamano: 15)),
              secondary: const Icon(Icons.pets_outlined, color: C.verde500),
              value: _f.mascotas,
              onChanged: (v) => setState(() => _f.mascotas = v),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _aplicar, child: Text(tr('Ver resultados'))),
          ]),
        ),
      ),
    );
  }
}

/// Hoja inferior para escribir la búsqueda en lenguaje natural.
class _HojaIA extends StatefulWidget {
  const _HojaIA();

  @override
  State<_HojaIA> createState() => _HojaIAState();
}

class _HojaIAState extends State<_HojaIA> {
  final _frase = TextEditingController();
  bool _ocupado = false;
  bool _noEntendio = false;

  @override
  void dispose() {
    _frase.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_frase.text.trim().length < 3 || _ocupado) return;
    setState(() {
      _ocupado = true;
      _noEntendio = false;
    });
    try {
      final r = await context.read<AsistenteIA>().interpretarBusqueda(_frase.text);
      if (!mounted) return;
      if (r.entendido) {
        Navigator.pop(context, r);
      } else {
        setState(() => _noEntendio = true);
      }
    } catch (e) {
      if (mounted) mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.auto_awesome, color: C.verde600, size: 20),
          const SizedBox(width: 8),
          Text(tr('Busca con tus palabras'), style: fuente(tamano: 18, peso: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        Text(tr('Escribe lo que buscas como se lo dirías a un amigo.'), style: fuente(tamano: 13, color: C.n600)),
        const SizedBox(height: 16),
        TextField(
          controller: _frase,
          autofocus: true,
          maxLength: 300,
          minLines: 2,
          maxLines: 4,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _enviar(),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: tr('Ej. habitación en Chapinero con wifi por menos de 900 mil')),
        ),
        if (_noEntendio) ...[
          AvisoInfo(tr('No encontré tipo, barrio, precio ni servicios en tu frase. Prueba, por ejemplo: «apartaestudio en Teusaquillo hasta 1,2 millones».')),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          onPressed: _ocupado || _frase.text.trim().length < 3 ? null : _enviar,
          icon: const Icon(Icons.auto_awesome),
          label: Text(_ocupado ? tr('Pensando…') : tr('Buscar con IA')),
        ),
      ]),
    );
  }
}
