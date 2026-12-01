import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/errores.dart';
import '../../dominio/modelos.dart';
import '../../nucleo/tema.dart';
import '../widgets/captcha.dart';
import '../widgets/comunes.dart';
import '../widgets/preferencias.dart';
import '../../nucleo/i18n.dart';

/// C03 · Registro con selección de rol (estudiante o arrendador).
class RegistroPantalla extends StatefulWidget {
  const RegistroPantalla({super.key});

  @override
  State<RegistroPantalla> createState() => _RegistroPantallaState();
}

class _RegistroPantallaState extends State<RegistroPantalla> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _telefono = TextEditingController();
  final _universidad = TextEditingController();
  final _clave = TextEditingController();
  final _captcha = ControlCaptcha();
  String _rol = 'estudiante';
  bool _ver = false;

  @override
  void dispose() {
    for (final c in [_nombre, _correo, _telefono, _universidad, _clave]) {
      c.dispose();
    }
    _captcha.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final navegador = Navigator.of(context);
    if (!_captcha.listo) {
      mostrarError(context, ErrorApi(tr('Confirma que no eres un robot')));
      return;
    }
    try {
      await context.read<Sesion>().registrarse(DatosRegistro(
            nombre: _nombre.text.trim(),
            correo: _correo.text.trim(),
            contrasena: _clave.text,
            telefono: _telefono.text.trim(),
            rol: _rol,
            universidad: _rol == 'estudiante' ? _universidad.text.trim() : null,
            captchaToken: _captcha.token,
          ));
      // La raíz ya cambió a la app del rol; se cierra esta pantalla para mostrarla.
      navegador.popUntil((r) => r.isFirst);
    } catch (e) {
      _captcha.reiniciar();
      if (mounted) mostrarError(context, e);
    }
  }

  Widget _opcionRol(String valor, String titulo, String detalle, IconData icono) {
    final activo = _rol == valor;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _rol = valor),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: activo ? C.verde50 : C.n0,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: activo ? C.verde600 : C.n200, width: activo ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, color: activo ? C.verde600 : C.n600),
            const SizedBox(height: 8),
            Text(titulo, style: fuente(tamano: 15, peso: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(detalle, style: fuente(tamano: 12, color: C.n600)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Crear cuenta')), actions: const [BotonesPreferencias(), SizedBox(width: 8)]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(tr('¿Cómo vas a usar UniArrienda?'), style: fuente(tamano: 16, peso: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(children: [
                _opcionRol('estudiante', tr('Estudiante'), tr('Busco dónde vivir'), Icons.school_outlined),
                const SizedBox(width: 12),
                _opcionRol('arrendador', tr('Arrendador'), tr('Quiero publicar'), Icons.key_outlined),
              ]),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: tr('Nombre completo'), prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v == null || v.trim().length < 2) ? tr('Mínimo 2 caracteres') : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(labelText: tr('Correo'), prefixIcon: Icon(Icons.mail_outline)),
                validator: (v) => (v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()))
                    ? tr('Escribe un correo válido')
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _telefono,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: tr('Teléfono'), prefixIcon: Icon(Icons.phone_outlined)),
                validator: (v) => (v == null || v.trim().length < 7) ? tr('Mínimo 7 dígitos') : null,
              ),
              if (_rol == 'estudiante') ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _universidad,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: tr('Universidad'), prefixIcon: Icon(Icons.account_balance_outlined)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? tr('Escribe tu universidad') : null,
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _clave,
                obscureText: !_ver,
                decoration: InputDecoration(
                  labelText: tr('Contraseña'),
                  helperText: tr('Mínimo 8 caracteres'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _ver = !_ver),
                  ),
                ),
                validator: (v) => (v == null || v.length < 8) ? tr('Mínimo 8 caracteres') : null,
              ),
              CampoCaptcha(control: _captcha),
              const SizedBox(height: 28),
              BotonCarga(texto: tr('Crear cuenta'), accion: _registrar),
            ]),
          ),
        ),
      ),
    );
  }
}
