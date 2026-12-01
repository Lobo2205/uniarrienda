import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/modelos_admin.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import 'comunes_admin.dart';
import '../../nucleo/i18n.dart';

/// AD02 · Usuarios: buscar, filtrar por rol, eliminar y crear administradores.
class UsuariosAdmin extends StatefulWidget {
  final String? rolInicial;
  const UsuariosAdmin({super.key, this.rolInicial});

  @override
  State<UsuariosAdmin> createState() => _UsuariosAdminState();
}

class _UsuariosAdminState extends State<UsuariosAdmin> {
  static const _roles = <(String?, String)>[
    (null, 'Todos'),
    ('estudiante', 'Estudiantes'),
    ('arrendador', 'Arrendadores'),
    ('administrador', 'Administradores'),
  ];

  late String? _rol = widget.rolInicial;
  String _texto = '';
  int _version = 0; // cambia la key de la lista para volver a consultar

  void _recargar() => setState(() => _version++);

  Future<void> _eliminar(UsuarioAdmin u) async {
    final extra = u.rol == 'arrendador' && u.inmuebles > 0
        ? tr(' También se borrarán sus {0} inmueble(s) y las solicitudes que recibieron.', {'0': u.inmuebles})
        : u.rol == 'estudiante' && u.solicitudes > 0
            ? tr(' También se borrarán sus {0} solicitud(es).', {'0': u.solicitudes})
            : '';
    final si = await confirmar(context,
        titulo: tr('Eliminar usuario'),
        mensaje: tr('Se eliminará la cuenta de {0} ({1}).{2} Esta acción no se puede deshacer.', {'0': u.nombre, '1': u.correo, '2': extra}),
        si: tr('Eliminar'),
        peligro: true);
    if (!si || !mounted) return;
    try {
      await context.read<RepositorioAdmin>().eliminarUsuario(u.id);
      if (!mounted) return;
      mostrarOk(context, tr('Usuario eliminado'));
      _recargar();
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  Future<void> _nuevoAdmin() async {
    final creado = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const NuevoAdminPantalla()));
    if (creado == true) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RepositorioAdmin>();
    final yo = context.read<Sesion>().usuario!;

    return SafeArea(
      child: Column(children: [
        EncabezadoAdmin(tr('Usuarios'), tr('Todas las cuentas registradas'),
            accion: IconButton.filled(
              tooltip: tr('Nuevo administrador'),
              onPressed: _nuevoAdmin,
              style: IconButton.styleFrom(backgroundColor: C.verde600),
              icon: const Icon(Icons.person_add_alt_1, color: C.blanco),
            )),
        BuscadorAdmin(pista: tr('Buscar por nombre o correo'), alBuscar: (v) => setState(() => _texto = v)),
        FiltrosAdmin<String?>(opciones: _roles, actual: _rol, alElegir: (r) => setState(() => _rol = r)),
        Expanded(
          child: CargaPaginada<UsuarioAdmin>(
            key: ValueKey('$_rol|$_texto|$_version'),
            cargar: (desde) => repo.usuarios(rol: _rol, texto: _texto, desde: desde),
            constructor: (context, lista, total, recargar, pie) {
              if (lista.isEmpty) {
                return EstadoVacio(
                    icono: Icons.person_search, titulo: tr('Sin resultados'), mensaje: tr('No hay usuarios con esos filtros.'));
              }
              return RefreshIndicator(
                onRefresh: recargar,
                child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
                  for (final u in lista)
                    TarjetaAdmin(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: C.verde50,
                          child: Text(iniciales(u.nombre),
                              style: fuente(tamano: 14, peso: FontWeight.w800, color: C.verde700)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(u.id == yo.id ? tr('{0} (tú)', {'0': u.nombre}) : u.nombre,
                                style: fuente(tamano: 15, peso: FontWeight.w700)),
                            LineaAdmin(Icons.mail_outline, u.correo),
                            LineaAdmin(Icons.phone_outlined, u.telefono),
                            if (u.rol == 'arrendador') LineaAdmin(Icons.apartment_outlined, tr('{0} inmueble(s)', {'0': u.inmuebles})),
                            if (u.rol == 'estudiante')
                              LineaAdmin(Icons.school_outlined, '${u.universidad ?? ''} · ${tr('{0} solicitud(es)', {'0': u.solicitudes})}'),
                            const SizedBox(height: 8),
                            EtiquetaEstado(u.rol),
                          ]),
                        ),
                        IconButton(
                          tooltip: u.id == yo.id ? tr('No puedes eliminar tu propia cuenta') : tr('Eliminar'),
                          onPressed: u.id == yo.id ? null : () => _eliminar(u),
                          icon: Icon(Icons.delete_outline, color: u.id == yo.id ? C.n200 : C.rojo700),
                        ),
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

/// Formulario para que un administrador cree a otro.
class NuevoAdminPantalla extends StatefulWidget {
  const NuevoAdminPantalla({super.key});

  @override
  State<NuevoAdminPantalla> createState() => _NuevoAdminPantallaState();
}

class _NuevoAdminPantallaState extends State<NuevoAdminPantalla> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _telefono = TextEditingController();
  final _clave = TextEditingController();
  bool _verClave = false;

  @override
  void dispose() {
    for (final c in [_nombre, _correo, _telefono, _clave]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _crear() async {
    if (!_form.currentState!.validate()) return;
    try {
      await context.read<RepositorioAdmin>().crearAdministrador(
            nombre: _nombre.text,
            correo: _correo.text,
            contrasena: _clave.text,
            telefono: _telefono.text,
          );
      if (!mounted) return;
      mostrarOk(context, tr('Administrador {0} creado', {'0': _nombre.text.trim()}));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Nuevo administrador'))),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          AvisoInfo(tr('Tendrá acceso completo al panel. Compártele la contraseña por un medio seguro.')),
          const SizedBox(height: 20),
          TextFormField(
            controller: _nombre,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: tr('Nombre'), prefixIcon: Icon(Icons.person_outline)),
            validator: (v) => (v ?? '').trim().length < 2 ? tr('Escribe el nombre') : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _correo,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: tr('Correo'), prefixIcon: Icon(Icons.mail_outline)),
            validator: (v) => RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim()) ? null : tr('Correo no válido'),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _telefono,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: tr('Teléfono'), prefixIcon: Icon(Icons.phone_outlined)),
            validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 7 ? tr('Mínimo 7 dígitos') : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _clave,
            obscureText: !_verClave,
            decoration: InputDecoration(
              labelText: tr('Contraseña inicial'),
              helperText: tr('Mínimo 8 caracteres'),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_verClave ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _verClave = !_verClave),
              ),
            ),
            validator: (v) => (v ?? '').length < 8 ? tr('Mínimo 8 caracteres') : null,
          ),
        ]),
      ),
      bottomNavigationBar: BarraAccion(
        child: BotonCarga(texto: tr('Crear administrador'), icono: Icons.check, accion: _crear),
      ),
    );
  }
}
