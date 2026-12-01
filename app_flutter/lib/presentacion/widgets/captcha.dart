import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../aplicacion/sesion.dart';
import '../../dominio/modelos.dart';
import '../../nucleo/tema.dart';

/// Estado del captcha que comparten el formulario y el widget.
class ControlCaptcha extends ChangeNotifier {
  ConfigCaptcha? config;
  String? token;
  int vuelta = 0; // al cambiar, el widget se vuelve a crear (token nuevo)

  bool get activo => config?.activo == true && config?.claveSitio != null;

  /// true si se puede enviar el formulario (captcha resuelto o apagado).
  bool get listo => !activo || token != null;

  void _token(String? t) {
    token = t;
    notifyListeners();
  }

  /// Los tokens sirven una sola vez: después de un intento fallido hay que resolverlo de nuevo.
  void reiniciar() {
    token = null;
    vuelta++;
    notifyListeners();
  }
}

/// Captcha de Cloudflare Turnstile dentro de un WebView pequeño.
/// El HTML se arma aquí con la clave pública que entrega GET /captcha/config.
class CampoCaptcha extends StatefulWidget {
  final ControlCaptcha control;
  const CampoCaptcha({super.key, required this.control});

  @override
  State<CampoCaptcha> createState() => _CampoCaptchaState();
}

class _CampoCaptchaState extends State<CampoCaptcha> {
  @override
  void initState() {
    super.initState();
    widget.control.addListener(_refrescar);
    if (widget.control.config == null) {
      context.read<Sesion>().configCaptcha().then((c) {
        widget.control.config = c;
        _refrescar();
      });
    }
  }

  @override
  void dispose() {
    widget.control.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.control;
    if (!c.activo) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: 70,
        child: _WebTurnstile(key: ValueKey(c.vuelta), clave: c.config!.claveSitio!, alToken: c._token),
      ),
    );
  }
}

class _WebTurnstile extends StatefulWidget {
  final String clave;
  final ValueChanged<String?> alToken;
  const _WebTurnstile({super.key, required this.clave, required this.alToken});

  @override
  State<_WebTurnstile> createState() => _WebTurnstileState();
}

class _WebTurnstileState extends State<_WebTurnstile> {
  late final WebViewController _web;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel('UniArrienda',
          onMessageReceived: (m) => widget.alToken(m.message.isEmpty ? null : m.message))
      // baseUrl localhost: Turnstile valida el dominio de la página; "localhost" se agrega en Cloudflare.
      ..loadHtmlString(_html(widget.clave), baseUrl: 'http://localhost');
  }

  String _html(String clave) {
    final idioma = Localizations.maybeLocaleOf(context)?.languageCode ?? 'es';
    final tema = esOscuro ? 'dark' : 'light';
    return '''<!doctype html><html><head>
<meta name="viewport" content="width=device-width,initial-scale=1">
<script src="https://challenges.cloudflare.com/turnstile/v0/api.js" async defer></script>
<style>html,body{margin:0;padding:0;background:transparent}</style></head><body>
<div class="cf-turnstile" data-sitekey="$clave" data-language="$idioma" data-theme="$tema" data-size="flexible"
 data-callback="listo" data-expired-callback="vencido" data-error-callback="vencido"></div>
<script>function listo(t){UniArrienda.postMessage(t)} function vencido(){UniArrienda.postMessage('')}</script>
</body></html>''';
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _web);
}
