import 'package:flutter/material.dart';

import '../comun/perfil.dart';
import 'panel_arrendador.dart';
import 'mis_inmuebles.dart';
import 'solicitudes_recibidas.dart';
import '../../nucleo/i18n.dart';

/// Pestaña activa del arrendador (global, igual que en el estudiante).
final pestanaArrendador = ValueNotifier<int>(0);

/// Navegación inferior del arrendador: Inicio · Inmuebles · Solicitudes · Perfil.
class ShellArrendador extends StatefulWidget {
  const ShellArrendador({super.key});

  @override
  State<ShellArrendador> createState() => _ShellArrendadorState();
}

class _ShellArrendadorState extends State<ShellArrendador> {
  int _version = 0;

  @override
  void initState() {
    super.initState();
    pestanaArrendador.value = 0;
    pestanaArrendador.addListener(_alCambiar);
  }

  @override
  void dispose() {
    pestanaArrendador.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    final k = pestanaArrendador.value;
    final pantallas = [
      PanelArrendador(key: ValueKey('p$_version')),
      MisInmueblesPantalla(key: ValueKey('m$_version')),
      SolicitudesRecibidasPantalla(key: ValueKey('s$_version')),
      const PerfilPantalla(),
    ];
    return Scaffold(
      body: pantallas[k],
      bottomNavigationBar: NavigationBar(
        selectedIndex: k,
        onDestinationSelected: (i) {
          if (i == k) {
            setState(() => _version++);
          } else {
            pestanaArrendador.value = i;
          }
        },
        destinations: [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: tr('Inicio')),
          NavigationDestination(icon: Icon(Icons.apartment_outlined), selectedIcon: Icon(Icons.apartment), label: tr('Inmuebles')),
          NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox), label: tr('Solicitudes')),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('Perfil')),
        ],
      ),
    );
  }
}
