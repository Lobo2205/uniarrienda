import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../dominio/modelos.dart';
import '../../dominio/puertos.dart';
import '../../nucleo/formato.dart';
import '../../nucleo/tema.dart';
import '../widgets/comunes.dart';
import 'shell_estudiante.dart';
import '../../nucleo/i18n.dart';

/// E09 · Confirmar solicitud: el estudiante revisa los requisitos y envía.
class SolicitarPantalla extends StatefulWidget {
  final Inmueble inmueble;
  const SolicitarPantalla({super.key, required this.inmueble});

  @override
  State<SolicitarPantalla> createState() => _SolicitarPantallaState();
}

class _SolicitarPantallaState extends State<SolicitarPantalla> {
  late final List<bool> _marcados = List.filled(widget.inmueble.requisitos.length, false);
  bool _acepto = false;

  bool get _listo => _acepto && _marcados.every((m) => m);

  Future<void> _enviar() async {
    try {
      await context.read<RepositorioSolicitudes>().crear(widget.inmueble.id);
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => _SolicitudEnviada(inmueble: widget.inmueble)));
    } catch (e) {
      if (mounted) mostrarError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.inmueble;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Solicitar inmueble'))),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        MiniInmueble(foto: i.portada, titulo: i.titulo, subtitulo: i.barrio, precio: i.precio),
        const SizedBox(height: 24),
        if (i.requisitos.isNotEmpty) ...[
          TituloSeccion(tr('Confirma que cumples los requisitos')),
          for (var k = 0; k < i.requisitos.length; k++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _marcados[k],
              onChanged: (v) => setState(() => _marcados[k] = v ?? false),
              title: Text(i.requisitos[k], style: fuente(tamano: 14)),
            ),
          const SizedBox(height: 16),
        ],
        TituloSeccion(tr('¿Qué pasa después?')),
        Pasos([
          (tr('Envías la solicitud'), tr('El arrendador recibe tu perfil'), true),
          (tr('El arrendador la revisa'), tr('Puede aprobarla o rechazarla'), false),
          (tr('Pagas el primer mes'), tr('Desde la app, con Stripe'), false),
          (tr('Reserva confirmada'), tr('¡Listo para mudarte!'), false),
        ]),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _acepto,
          onChanged: (v) => setState(() => _acepto = v ?? false),
          title: Text(tr('Autorizo compartir mi nombre y universidad con el arrendador'),
              style: fuente(tamano: 13, color: C.n600)),
        ),
      ]),
      bottomNavigationBar: BarraAccion(
        child: BotonCarga(texto: tr('Enviar solicitud · {0}/mes', {'0': pesos(i.precio)}), accion: _listo ? _enviar : null),
      ),
    );
  }
}

/// E10 · Confirmación de solicitud enviada.
class _SolicitudEnviada extends StatelessWidget {
  final Inmueble inmueble;
  const _SolicitudEnviada({required this.inmueble});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: C.verde50, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, size: 56, color: C.verde600),
            ),
            const SizedBox(height: 24),
            Text(tr('¡Solicitud enviada!'), style: fuente(tamano: 24, peso: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(tr('Le avisamos al arrendador de "{0}". Revisa su respuesta en "Mis solicitudes".', {'0': inmueble.titulo}),
                textAlign: TextAlign.center, style: fuente(tamano: 14, color: C.n600, alto: 1.5)),
            const Spacer(),
            FilledButton(
              onPressed: () {
                Navigator.popUntil(context, (r) => r.isFirst);
                pestanaEstudiante.value = 2;
              },
              child: Text(tr('Ver mis solicitudes')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
              child: Text(tr('Seguir buscando')),
            ),
          ]),
        ),
      ),
    );
  }
}
