import 'package:flutter/material.dart';

import '../../dominio/modelos.dart';
import '../comun/perfil.dart';
import 'busqueda.dart';
import 'inicio_estudiante.dart';
import 'mis_solicitudes.dart';
import '../../nucleo/i18n.dart';

/// Pestaña activa del estudiante. Es global para que pantallas apiladas
/// (p. ej. "Solicitud enviada") puedan volver y saltar a "Solicitudes".
final pestanaEstudiante = ValueNotifier<int>(0);

/// Navegación inferior del estudiante: Inicio · Buscar · Solicitudes · Perfil.
class ShellEstudiante extends StatefulWidget {
  const ShellEstudiante({super.key});

  @override
  State<ShellEstudiante> createState() => _ShellEstudianteState();
}

class _ShellEstudianteState extends State<ShellEstudiante> {
  int _version = 0; // cambia cada vez que se toca una pestaña → la pantalla se vuelve a cargar
  Filtros _filtrosBusqueda = Filtros();

  @override
  void initState() {
    super.initState();
    pestanaEstudiante.value = 0;
    pestanaEstudiante.addListener(_alCambiar);
  }

  @override
  void dispose() {
    pestanaEstudiante.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() => setState(() => _version++);

  void _irABuscar(Filtros f) {
    _filtrosBusqueda = f;
    pestanaEstudiante.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    final k = pestanaEstudiante.value;
    final pantallas = [
      InicioEstudiante(key: ValueKey('i$_version'), alBuscar: _irABuscar),
      BusquedaPantalla(key: ValueKey('b$_version'), filtrosIniciales: _filtrosBusqueda),
      MisSolicitudesPantalla(key: ValueKey('s$_version')),
      const PerfilPantalla(),
    ];
    return Scaffold(
      body: pantallas[k],
      bottomNavigationBar: NavigationBar(
        selectedIndex: k,
        onDestinationSelected: (i) {
          if (i != 1) _filtrosBusqueda = Filtros();
          if (i == k) {
            setState(() => _version++);
          } else {
            pestanaEstudiante.value = i;
          }
        },
        destinations: [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: tr('Inicio')),
          NavigationDestination(icon: Icon(Icons.search), selectedIcon: Icon(Icons.search), label: tr('Buscar')),
          NavigationDestination(
              icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: tr('Solicitudes')),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('Perfil')),
        ],
      ),
    );
  }
}
