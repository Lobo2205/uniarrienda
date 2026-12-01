import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'aplicacion/preferencias.dart';
import 'aplicacion/sesion.dart';
import 'datos/api_admin.dart';
import 'datos/api_auth.dart';
import 'datos/api_ia.dart';
import 'datos/api_inmuebles.dart';
import 'datos/api_solicitudes.dart';
import 'datos/cliente_api.dart';
import 'dominio/puertos.dart';
import 'nucleo/tema.dart';
import 'presentacion/admin/shell_admin.dart';
import 'presentacion/arrendador/shell_arrendador.dart';
import 'presentacion/comun/login.dart';
import 'presentacion/estudiante/shell_estudiante.dart';
import 'presentacion/widgets/comunes.dart';

/// Raíz de composición: aquí (y solo aquí) se decide qué adaptador implementa cada puerto.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferencias = await Preferencias.cargar(); // tema e idioma antes del primer cuadro
  final api = ClienteApi();
  final auth = ApiAuth(api);
  runApp(
    MultiProvider(
      providers: [
        Provider<RepositorioInmuebles>.value(value: ApiInmuebles(api)),
        Provider<RepositorioSolicitudes>.value(value: ApiSolicitudes(api)),
        Provider<RepositorioAdmin>.value(value: ApiAdmin(api)),
        Provider<AsistenteIA>.value(value: ApiIA(api)),
        ChangeNotifierProvider.value(value: preferencias),
        ChangeNotifierProvider(create: (_) => Sesion(auth)..iniciar()),
      ],
      child: const UniArriendaApp(),
    ),
  );
}

class UniArriendaApp extends StatelessWidget {
  const UniArriendaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Preferencias>();
    // La key obliga a reconstruir toda la app al cambiar tema o idioma: los colores (C.*) y los
    // textos (tr) se leen al dibujar, así que todo debe volver a dibujarse.
    return MaterialApp(
      key: ValueKey('${p.oscuro}-${p.idioma}'),
      title: 'UniArrienda',
      debugShowCheckedModeBanner: false,
      theme: temaCampus(),
      locale: p.idioma == 'en' ? const Locale('en') : const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO'), Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Raiz(),
    );
  }
}

/// Decide qué mostrar según la sesión: splash, error de conexión, login o la app del rol.
class Raiz extends StatelessWidget {
  const Raiz({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<Sesion>();
    if (sesion.iniciando) return const _Splash();
    if (sesion.errorInicio != null) {
      return Scaffold(
        body: SafeArea(child: VistaError(mensaje: sesion.errorInicio!, alReintentar: sesion.iniciar)),
      );
    }
    final u = sesion.usuario;
    if (u == null) return const LoginPantalla();
    // La key fuerza a reconstruir todo si cambia el usuario (cerrar sesión y entrar con otro).
    if (u.esAdministrador) return ShellAdmin(key: ValueKey('ad${u.id}'));
    return u.esArrendador ? ShellArrendador(key: ValueKey('a${u.id}')) : ShellEstudiante(key: ValueKey('e${u.id}'));
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.verde600,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.home_work_rounded, size: 64, color: C.blanco),
            const SizedBox(height: 16),
            Text('UniArrienda', style: fuente(tamano: 28, peso: FontWeight.w800, color: C.blanco)),
            const SizedBox(height: 24),
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(color: C.blanco, strokeWidth: 3)),
          ],
        ),
      ),
    );
  }
}
