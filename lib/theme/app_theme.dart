import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta y temas (claro / oscuro) de la app. Estilo cálido, natural y minimalista.
class AppColors {
  // Modo claro
  static const crema = Color(0xFFF3EEE6);
  static const superficie = Color(0xFFFBF8F3);
  static const oliva = Color(0xFF4A5535);
  static const salvia = Color(0xFF8A9A7B);
  static const dorado = Color(0xFFC9A96E);
  static const texto = Color(0xFF2B2A26);

  // Modo oscuro
  static const fondoOscuro = Color(0xFF1F1C19);
  static const tarjetaOscura = Color(0xFF2A2622);
  static const textoClaro = Color(0xFFF3EEE6);
}

class AppTheme {
  static const double radio = 24;

  static ThemeData claro() => _build(
        brightness: Brightness.light,
        fondo: AppColors.crema,
        superficie: AppColors.superficie,
        primario: AppColors.oliva,
        sobrePrimario: Colors.white,
        texto: AppColors.texto,
        acento: AppColors.salvia,
      );

  static ThemeData oscuro() => _build(
        brightness: Brightness.dark,
        fondo: AppColors.fondoOscuro,
        superficie: AppColors.tarjetaOscura,
        primario: AppColors.dorado,
        sobrePrimario: AppColors.fondoOscuro,
        texto: AppColors.textoClaro,
        acento: AppColors.salvia,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color fondo,
    required Color superficie,
    required Color primario,
    required Color sobrePrimario,
    required Color texto,
    required Color acento,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.oliva,
      brightness: brightness,
    ).copyWith(
      primary: primario,
      onPrimary: sobrePrimario,
      secondary: acento,
      tertiary: AppColors.dorado,
      surface: superficie,
      onSurface: texto,
      surfaceContainerHighest: brightness == Brightness.light
          ? const Color(0xFFEAE3D8)
          : const Color(0xFF38332E),
      outlineVariant: texto.withValues(alpha: 0.12),
    );

    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final inter = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: texto,
      displayColor: texto,
    );
    TextStyle serif(double size, {FontWeight w = FontWeight.w600}) =>
        GoogleFonts.playfairDisplay(
            fontSize: size, fontWeight: w, color: texto, height: 1.2);

    final textTheme = inter.copyWith(
      displaySmall: serif(34, w: FontWeight.w700),
      headlineMedium: serif(28),
      headlineSmall: serif(24),
      titleLarge: serif(21),
      titleMedium: GoogleFonts.playfairDisplay(
          fontSize: 17, fontWeight: FontWeight.w600, color: texto),
    );

    OutlineInputBorder borde(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: c, width: w),
        );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: fondo,
      textTheme: textTheme,
      cardColor: superficie,
      cardTheme: CardThemeData(
        color: superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: texto,
        centerTitle: true,
        titleTextStyle: serif(20),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primario,
          foregroundColor: sobrePrimario,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: texto,
          shape: const StadiumBorder(),
          side: BorderSide(color: texto.withValues(alpha: 0.2)),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: superficie,
        selectedColor: primario,
        labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: texto),
        secondaryLabelStyle: GoogleFonts.inter(
            fontSize: 13, fontWeight: FontWeight.w600, color: sobrePrimario),
        checkmarkColor: sobrePrimario,
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficie,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: borde(Colors.transparent),
        enabledBorder: borde(texto.withValues(alpha: 0.08)),
        focusedBorder: borde(primario, 1.6),
        errorBorder: borde(Colors.redAccent),
        focusedErrorBorder: borde(Colors.redAccent, 1.6),
        hintStyle: TextStyle(color: texto.withValues(alpha: 0.45)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: brightness == Brightness.light ? AppColors.oliva : AppColors.dorado,
        contentTextStyle: TextStyle(
            color: brightness == Brightness.light ? Colors.white : AppColors.fondoOscuro),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: superficie,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? sobrePrimario : texto.withValues(alpha: 0.5)),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? primario : texto.withValues(alpha: 0.12)),
        trackOutlineColor: WidgetStatePropertyAll(Colors.transparent),
      ),
      // Se usan las transiciones por defecto de Android (compatibles con el
      // gesto de "atrás" predictivo de Android 14-16).
    );
  }

  /// Sombra suave y difusa usada en tarjetas.
  static List<BoxShadow> sombra(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: oscuro ? 0.35 : 0.07),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ];
  }
}
