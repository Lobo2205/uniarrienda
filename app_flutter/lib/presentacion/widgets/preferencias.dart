import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/preferencias.dart';
import '../../nucleo/i18n.dart';
import '../../nucleo/tema.dart';

/// Botones compactos de tema e idioma (pantallas de login y registro).
class BotonesPreferencias extends StatelessWidget {
  const BotonesPreferencias({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Preferencias>();
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: p.oscuro ? tr('Cambiar a modo claro') : tr('Cambiar a modo oscuro'),
        onPressed: () => p.cambiarTema(!p.oscuro),
        icon: Icon(p.oscuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: C.n600),
      ),
      TextButton.icon(
        onPressed: () => p.cambiarIdioma(p.idioma == 'es' ? 'en' : 'es'),
        icon: Icon(Icons.language, size: 18, color: C.n600),
        label: Text(p.idioma == 'es' ? 'ES' : 'EN', style: fuente(tamano: 13, peso: FontWeight.w700, color: C.n600)),
      ),
    ]);
  }
}

/// Sección "Preferencias" del perfil: interruptor de modo oscuro e idioma.
class SeccionPreferencias extends StatelessWidget {
  const SeccionPreferencias({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Preferencias>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        SwitchListTile(
          value: p.oscuro,
          onChanged: p.cambiarTema,
          secondary: Icon(Icons.dark_mode_outlined, color: C.n600),
          title: Text(tr('Modo oscuro'), style: fuente(tamano: 15, peso: FontWeight.w600)),
        ),
        Divider(color: C.n100),
        ListTile(
          leading: Icon(Icons.language, color: C.n600),
          title: Text(tr('Idioma'), style: fuente(tamano: 15, peso: FontWeight.w600)),
          trailing: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'es', label: Text('ES')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {p.idioma},
            onSelectionChanged: (s) => p.cambiarIdioma(s.first),
          ),
        ),
      ]),
    );
  }
}
