import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../comun/detalle_inmueble.dart';
import '../widgets/comunes.dart';
import '../../nucleo/i18n.dart';

/// E01 · Inicio del estudiante: saludo, buscador, tipos y publicaciones recientes.
class InicioEstudiante extends StatelessWidget {
  final void Function(Filtros filtros) alBuscar;
  const InicioEstudiante({super.key, required this.alBuscar});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Sesion>().usuario!;
    final repo = context.read<RepositorioInmuebles>();
    final nombre = u.nombre.split(' ').first;

    return SafeArea(
      child: CargaAsync<List<Inmueble>>(
        cargar: () async => (await repo.buscar(Filtros())).elementos,
        constructor: (context, inmuebles, recargar) => RefreshIndicator(
          onRefresh: recargar,
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Hola, {0} 👋', {'0': nombre}), style: fuente(tamano: 22, peso: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(u.universidad == null ? tr('Encuentra tu próximo hogar') : tr('Vivienda cerca de {0}', {'0': u.universidad}),
                      style: fuente(tamano: 14, color: C.n600)),
                ]),
              ),
              CircleAvatar(
                radius: 22,
                backgroundColor: C.verde50,
                child: Text(iniciales(u.nombre), style: fuente(tamano: 15, peso: FontWeight.w800, color: C.verde700)),
              ),
            ]),
            const SizedBox(height: 20),
            // Buscador falso: al tocarlo abre la pestaña Buscar.
            InkWell(
              onTap: () => alBuscar(Filtros()),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: C.n50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: C.n100),
                ),
                child: Row(children: [
                  Icon(Icons.search, color: C.n600),
                  const SizedBox(width: 10),
                  Text(tr('Busca por barrio o título'), style: fuente(tamano: 15, color: C.n400)),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final t in tiposInmueble.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChipSel(texto: tr(t.value), activo: false, onTap: () => alBuscar(Filtros(tipo: t.key))),
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            TituloSeccion(tr('Publicados recientemente'),
                accion: TextButton(onPressed: () => alBuscar(Filtros()), child: Text(tr('Ver todo')))),
            if (inmuebles.isEmpty)
              EstadoVacio(
                icono: Icons.home_outlined,
                titulo: tr('Aún no hay inmuebles'),
                mensaje: tr('Cuando los arrendadores publiquen, aparecerán aquí.'),
              )
            else
              for (final i in inmuebles.take(10))
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: TarjetaInmueble(
                    inmueble: i,
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => DetalleInmueblePantalla(idInmueble: i.id))),
                  ),
                ),
          ]),
        ),
      ),
    );
  }
}
