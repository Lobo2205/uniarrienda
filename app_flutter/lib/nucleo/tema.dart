import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colores de la guía de estilo "Campus".
/// Colores de la guía "Campus".
/// Los que cambian con el tema son getters: devuelven el tono claro u oscuro según [esOscuro].
/// Los de marca (verde600, verde500, amarillo) y [blanco] (texto sobre fondos de color) no cambian.
class C {
  static const verde600 = Color(0xFF17795D);
  static const verde500 = Color(0xFF1E8E6E);
  static const amarillo = Color(0xFFF4C542);
  static const blanco = Color(0xFFFFFFFF);

  static Color get verde700 => esOscuro ? const Color(0xFF5FD0A5) : const Color(0xFF136A52);
  static Color get verde50 => esOscuro ? const Color(0xFF143B30) : const Color(0xFFE6F4EF);
  static Color get amarillo50 => esOscuro ? const Color(0xFF3A3114) : const Color(0xFFFDF4D6);
  static Color get ambar700 => esOscuro ? const Color(0xFFF2C14E) : const Color(0xFF8A6100);
  static Color get rojo700 => esOscuro ? const Color(0xFFFF8A80) : const Color(0xFFB42318);
  static Color get rojo50 => esOscuro ? const Color(0xFF3D1A17) : const Color(0xFFFDECEA);
  static Color get azul700 => esOscuro ? const Color(0xFF8CC4EC) : const Color(0xFF1F5F8B);
  static Color get azul50 => esOscuro ? const Color(0xFF15293A) : const Color(0xFFE7F0F7);
  static Color get n0 => esOscuro ? const Color(0xFF1B1F23) : const Color(0xFFFFFFFF);
  static Color get n50 => esOscuro ? const Color(0xFF111417) : const Color(0xFFF6F6F6);
  static Color get n100 => esOscuro ? const Color(0xFF2A2F35) : const Color(0xFFECECEC);
  static Color get n200 => esOscuro ? const Color(0xFF3B4148) : const Color(0xFFDADADA);
  static Color get n400 => esOscuro ? const Color(0xFF838B93) : const Color(0xFF9A9A9A);
  static Color get n600 => esOscuro ? const Color(0xFFAAB2BA) : const Color(0xFF6B6B6B);
  static Color get n900 => esOscuro ? const Color(0xFFECEFF1) : const Color(0xFF1E1E1E);
}

/// Tema actual. Lo cambia [Preferencias]; al cambiarlo la app se vuelve a dibujar completa.
bool esOscuro = false;

TextStyle fuente({double tamano = 15, FontWeight peso = FontWeight.w400, Color? color, double? alto}) =>
    GoogleFonts.plusJakartaSans(fontSize: tamano, fontWeight: peso, color: color ?? C.n900, height: alto);

ThemeData temaCampus() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: esOscuro ? Brightness.dark : Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.verde600,
      primary: C.verde600,
      surface: C.n0,
      onSurface: C.n900,
      brightness: esOscuro ? Brightness.dark : Brightness.light,
    ),
    scaffoldBackgroundColor: C.n0,
  );
  final borde = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: C.n200),
  );
  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(bodyColor: C.n900, displayColor: C.n900),
    appBarTheme: AppBarTheme(
      backgroundColor: C.n0,
      foregroundColor: C.n900,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: fuente(tamano: 18, peso: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.verde600,
        foregroundColor: C.blanco,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: fuente(tamano: 16, peso: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.verde700,
        side: const BorderSide(color: C.verde600, width: 1.5),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: fuente(tamano: 16, peso: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: esOscuro ? C.verde700 : C.verde600, textStyle: fuente(tamano: 14, peso: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.n0,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: borde,
      enabledBorder: borde,
      focusedBorder: borde.copyWith(borderSide: const BorderSide(color: C.verde600, width: 2)),
      errorBorder: borde.copyWith(borderSide: BorderSide(color: C.rojo700, width: 1.5)),
      focusedErrorBorder: borde.copyWith(borderSide: BorderSide(color: C.rojo700, width: 2)),
      labelStyle: fuente(tamano: 14, color: C.n600),
      hintStyle: fuente(tamano: 15, color: C.n400),
      errorStyle: fuente(tamano: 12, color: C.rojo700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.n0,
      indicatorColor: C.verde50,
      elevation: 3,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => fuente(tamano: 11, peso: FontWeight.w600, color: s.contains(WidgetState.selected) ? C.verde600 : C.n400),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? C.verde600 : C.n400),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: C.n100, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.verde600),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.blanco : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.verde600 : null),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.verde600 : null),
    ),
  );
}
