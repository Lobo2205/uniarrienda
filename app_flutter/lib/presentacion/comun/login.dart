import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/errores.dart';
import '../../nucleo/tema.dart';
import '../widgets/captcha.dart';
import '../widgets/comunes.dart';
import '../widgets/preferencias.dart';
import 'registro.dart';
import '../../nucleo/i18n.dart';

/// C02 · Iniciar sesión (ambos roles).
class LoginPantalla extends StatefulWidget {
  const LoginPantalla({super.key});

  @override
  State<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends State<LoginPantalla> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _captcha = ControlCaptcha();
  bool _ver = false;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    _captcha.dispose();
    super.dispose();
  }

  Future<void> _ingresar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (!_captcha.listo) {
      mostrarError(context, ErrorApi(tr('Confirma que no eres un robot')));
      return;
    }
    try {
      await context.read<Sesion>().ingresar(_correo.text.trim(), _clave.text, captcha: _captcha.token);
    } catch (e) {
      _captcha.reiniciar();
      if (mounted) mostrarError(context, e);
    }
  }

  void _demo(String correo) {
    _correo.text = correo;
    _clave.text = 'clave1234';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: const [BotonesPreferencias(), SizedBox(width: 8)]),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: C.verde600, borderRadius: BorderRadius.circular(24)),
                    child: const Icon(Icons.home_work_rounded, size: 44, color: C.blanco),
                  ),
                ),
                const SizedBox(height: 20),
                Text(tr('Bienvenido a UniArrienda'),
                    textAlign: TextAlign.center, style: fuente(tamano: 24, peso: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(tr('Encuentra o publica vivienda cerca de tu universidad'),
                    textAlign: TextAlign.center, style: fuente(tamano: 14, color: C.n600)),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: tr('Correo'), prefixIcon: Icon(Icons.mail_outline)),
                  validator: (v) => (v == null || !v.contains('@')) ? tr('Escribe un correo válido') : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _clave,
                  obscureText: !_ver,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _ingresar(),
                  decoration: InputDecoration(
                    labelText: tr('Contraseña'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_ver ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _ver = !_ver),
                    ),
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? tr('Escribe tu contraseña') : null,
                ),
                CampoCaptcha(control: _captcha),
                const SizedBox(height: 24),
                BotonCarga(texto: tr('Iniciar sesión'), accion: _ingresar),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(tr('¿No tienes cuenta?'), style: fuente(tamano: 14, color: C.n600)),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegistroPantalla())),
                    child: Text(tr('Regístrate')),
                  ),
                ]),
                const SizedBox(height: 24),
                // Accesos rápidos a los usuarios de la semilla (para la demostración).
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: C.n50, borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Usuarios de prueba'), style: fuente(tamano: 13, peso: FontWeight.w700, color: C.n600)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      ChipSel(texto: tr('Laura · estudiante'), activo: false, icono: Icons.school_outlined,
                          onTap: () => _demo('laura@uniarrienda.co')),
                      ChipSel(texto: tr('Carlos · arrendador'), activo: false, icono: Icons.key_outlined,
                          onTap: () => _demo('carlos@uniarrienda.co')),
                      ChipSel(texto: tr('Marta · arrendadora'), activo: false, icono: Icons.key_outlined,
                          onTap: () => _demo('marta@uniarrienda.co')),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
