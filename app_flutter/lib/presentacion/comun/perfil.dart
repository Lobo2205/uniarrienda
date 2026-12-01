import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../nucleo/config.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import '../widgets/preferencias.dart';
import '../../nucleo/i18n.dart';

/// E14 / A17 · Perfil (ambos roles).
class PerfilPantalla extends StatelessWidget {
  const PerfilPantalla({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<Sesion>();
    final u = sesion.usuario!;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Mi perfil'))),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: C.verde50,
            child: Text(iniciales(u.nombre), style: fuente(tamano: 28, peso: FontWeight.w800, color: C.verde700)),
          ),
        ),
        const SizedBox(height: 12),
        Text(u.nombre, textAlign: TextAlign.center, style: fuente(tamano: 20, peso: FontWeight.w800)),
        const SizedBox(height: 6),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: C.verde50, borderRadius: BorderRadius.circular(999)),
            child: Text(u.nombreRol,
                style: fuente(tamano: 12, peso: FontWeight.w700, color: C.verde700)),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(border: Border.all(color: C.n100), borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            FilaDato(tr('Correo'), u.correo),
            const Divider(),
            FilaDato(tr('Teléfono'), u.telefono),
            if (u.esEstudiante) ...[const Divider(), FilaDato(tr('Universidad'), u.universidad ?? '—')],
          ]),
        ),
        const SizedBox(height: 16),
        const SeccionPreferencias(),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditarPerfilPantalla())),
          icon: const Icon(Icons.edit_outlined),
          label: Text(tr('Editar perfil')),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () async {
            if (await confirmar(context, titulo: tr('Cerrar sesión'), mensaje: tr('¿Seguro que quieres salir?'), si: tr('Salir'))) {
              await sesion.salir();
            }
          },
          icon: Icon(Icons.logout, color: C.rojo700),
          label: Text(tr('Cerrar sesión'), style: fuente(tamano: 15, peso: FontWeight.w600, color: C.rojo700)),
        ),
        const SizedBox(height: 24),
        Text(tr('Servidor: {0}', {'0': Config.urlApi}), textAlign: TextAlign.center, style: fuente(tamano: 11, color: C.n400)),
      ]),
    );
  }
}

class EditarPerfilPantalla extends StatefulWidget {
  const EditarPerfilPantalla({super.key});

  @override
  State<EditarPerfilPantalla> createState() => _EditarPerfilPantallaState();
}

class _EditarPerfilPantallaState extends State<EditarPerfilPantalla> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  late final TextEditingController _telefono;
  late final TextEditingController _universidad;

  @override
  void initState() {
    super.initState();
    final u = context.read<Sesion>().usuario!;
    _nombre = TextEditingController(text: u.nombre);
    _telefono = TextEditingController(text: u.telefono);
    _universidad = TextEditingController(text: u.universidad ?? '');
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _universidad.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final sesion = context.read<Sesion>();
    try {
      await sesion.actualizarPerfil(
        nombre: _nombre.text.trim(),
        telefono: _telefono.text.trim(),
        universidad: sesion.usuario!.esEstudiante ? _universidad.text.trim() : null,
      );
      if (!mounted) return;
      mostrarOk(context, tr('Perfil actualizado'));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esEstudiante = context.read<Sesion>().usuario!.esEstudiante;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Editar perfil'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          TextFormField(
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: tr('Nombre completo')),
            validator: (v) => (v == null || v.trim().length < 2) ? tr('Mínimo 2 caracteres') : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _telefono,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: tr('Teléfono')),
            validator: (v) => (v == null || v.trim().length < 7) ? tr('Mínimo 7 dígitos') : null,
          ),
          if (esEstudiante) ...[
            const SizedBox(height: 14),
            TextFormField(controller: _universidad, decoration: InputDecoration(labelText: tr('Universidad'))),
          ],
        ]),
      ),
      bottomNavigationBar: BarraAccion(child: BotonCarga(texto: tr('Guardar cambios'), accion: _guardar)),
    );
  }
}
