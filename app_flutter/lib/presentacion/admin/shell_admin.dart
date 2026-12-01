import 'package:flutter/material.dart';

import '../comun/perfil.dart';
import 'actividad_admin.dart';
import 'inmuebles_admin.dart';
import 'resumen_admin.dart';
import 'usuarios_admin.dart';
import '../../nucleo/i18n.dart';

/// Pestaña activa del administrador (global, igual que en los otros roles).
/// [filtroInicialAdmin] permite que el resumen abra otra pestaña ya filtrada.
final pestanaAdmin = ValueNotifier<int>(0);
String? filtroInicialAdmin;

/// Abre una pestaña del admin con un filtro inicial (por ejemplo, inmuebles 'suspendido').
void irAPestanaAdmin(int pestana, {String? filtro}) {
  filtroInicialAdmin = filtro;
  pestanaAdmin.value = pestana;
}

/// Navegación inferior del administrador: Resumen · Usuarios · Inmuebles · Actividad · Perfil.
class ShellAdmin extends StatefulWidget {
  const ShellAdmin({super.key});

  @override
  State<ShellAdmin> createState() => _ShellAdminState();
}

class _ShellAdminState extends State<ShellAdmin> {
  int _version = 0;

  @override
  void initState() {
    super.initState();
    pestanaAdmin.value = 0;
    pestanaAdmin.addListener(_alCambiar);
  }

  @override
  void dispose() {
    pestanaAdmin.removeListener(_alCambiar);
    super.dispose();
  }

  void _alCambiar() => setState(() => _version++);

  @override
  Widget build(BuildContext context) {
    final k = pestanaAdmin.value;
    final filtro = filtroInicialAdmin;
    filtroInicialAdmin = null; // se usa una sola vez
    final pantallas = [
      ResumenAdmin(key: ValueKey('r$_version')),
      UsuariosAdmin(key: ValueKey('u$_version'), rolInicial: k == 1 ? filtro : null),
      InmueblesAdmin(key: ValueKey('i$_version'), estadoInicial: k == 2 ? filtro : null),
      ActividadAdmin(key: ValueKey('a$_version'), vistaInicial: k == 3 ? filtro : null),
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
            pestanaAdmin.value = i;
          }
        },
        destinations: [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: tr('Resumen')),
          NavigationDestination(icon: Icon(Icons.group_outlined), selectedIcon: Icon(Icons.group), label: tr('Usuarios')),
          NavigationDestination(icon: Icon(Icons.apartment_outlined), selectedIcon: Icon(Icons.apartment), label: tr('Inmuebles')),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: tr('Actividad')),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('Perfil')),
        ],
      ),
    );
  }
}
