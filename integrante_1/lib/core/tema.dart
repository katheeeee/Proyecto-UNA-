import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TemaApp {
  static const Color verdePrincipal = Color(0xFF438883);
  static const Color verdeOscuro = Color(0xFF1B4947);
  static const Color crema = Color(0xFFFEFCE5);
  static const Color cremaLogo = Color(0xFFF6EDC6);
  static const Color menta = Color(0xFFA5D9D5);
  static const Color blanco = Color(0xFFFFFFFF);
  static const Color textoPrincipal = Color(0xFF1B4947);
  static const Color textoSecundario = Color(0xFF4F6F6D);
  static const Color bordeSuave = Color(0xFFD7E7E5);
  static const Color fondo = Color(0xFFF7FAF9);
  static const Color fondoMenta = Color(0xFFE8F5F3);
  static const Color azulInstitucional = verdeOscuro;
  static const Color azulClaro = menta;

  static ThemeData get claro {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: verdeOscuro,
        primary: verdeOscuro,
        secondary: verdePrincipal,
        surface: blanco,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
    );
    final texto = GoogleFonts.poppinsTextTheme(base.textTheme)
        .apply(bodyColor: textoPrincipal, displayColor: textoPrincipal);
    return base.copyWith(
      textTheme: texto,
      scaffoldBackgroundColor: fondo,
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        foregroundColor: textoPrincipal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: texto.titleLarge?.copyWith(
          color: textoPrincipal,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: blanco,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: bordeSuave),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: crema,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: const TextStyle(color: textoSecundario),
        hintStyle: const TextStyle(color: Color(0xFF7A9492)),
        prefixIconColor: verdeOscuro,
        suffixIconColor: verdeOscuro,
        border: _borde(const Color(0xFFE8E6CF)),
        enabledBorder: _borde(const Color(0xFFE8E6CF)),
        focusedBorder: _borde(verdeOscuro, 1.4),
        errorBorder: _borde(const Color(0xFFD96C6C)),
        focusedErrorBorder: _borde(const Color(0xFFD96C6C), 1.4),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: verdeOscuro,
          foregroundColor: crema,
          minimumSize: const Size.fromHeight(52),
          elevation: 3,
          shadowColor: verdeOscuro.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: verdeOscuro,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: bordeSuave),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: verdeOscuro,
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return verdeOscuro;
          return crema;
        }),
        side: const BorderSide(color: cremaLogo, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: blanco,
        elevation: 0,
        indicatorColor: menta.withValues(alpha: 0.5),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((estados) {
          final seleccionado = estados.contains(WidgetState.selected);
          return GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
            color: seleccionado ? verdeOscuro : textoSecundario,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((estados) {
          final seleccionado = estados.contains(WidgetState.selected);
          return IconThemeData(
            color: seleccionado ? verdeOscuro : textoSecundario,
          );
        }),
      ),
      dividerTheme: const DividerThemeData(color: bordeSuave, thickness: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: verdeOscuro,
        contentTextStyle: GoogleFonts.poppins(color: crema),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static OutlineInputBorder _borde(Color color, [double ancho = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: ancho),
    );
  }
}
