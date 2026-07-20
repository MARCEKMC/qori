import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sistema de diseño de Qori: elegante, minimalista, cálido (paleta andina).
/// Oro (qori = oro en quechua) sobre marfil, con tinta profunda. Mucho aire.
class QoriColors {
  static const oro = Color(0xFFB07A1E); // oro andino, contraste AA sobre marfil
  static const oroSuave = Color(0xFFD9A441);
  static const marfil = Color(0xFFFBF8F2);
  static const marfil2 = Color(0xFFF3EDE1);
  static const tinta = Color(0xFF1E1B16);
  static const tintaSuave = Color(0xFF6B6253);
  static const verde = Color(0xFF2F5D50); // verde santuario
  static const terracota = Color(0xFFB2552F);

  // Oscuro
  static const nocheBg = Color(0xFF14110D);
  static const nocheSurf = Color(0xFF1E1A14);
  static const nocheTinta = Color(0xFFF4EFE6);
}

class QoriTheme {
  static ThemeData build({required bool oscuro, required bool altoContraste}) {
    final bg = oscuro ? QoriColors.nocheBg : QoriColors.marfil;
    final surf = oscuro ? QoriColors.nocheSurf : Colors.white;
    final tinta = oscuro ? QoriColors.nocheTinta : QoriColors.tinta;
    final tintaSuave =
        oscuro ? const Color(0xFFB9AE9B) : QoriColors.tintaSuave;
    final oro = oscuro ? QoriColors.oroSuave : QoriColors.oro;

    // Alto contraste: lleva fondo/texto a los extremos.
    final fondo = altoContraste ? (oscuro ? Colors.black : Colors.white) : bg;
    final texto = altoContraste ? (oscuro ? Colors.white : Colors.black) : tinta;

    final base = oscuro ? ThemeData.dark() : ThemeData.light();

    final textTheme = GoogleFonts.manropeTextTheme(base.textTheme).copyWith(
      displaySmall: GoogleFonts.fraunces(
        fontSize: 30, fontWeight: FontWeight.w600, color: texto, height: 1.15),
      headlineMedium: GoogleFonts.fraunces(
        fontSize: 25, fontWeight: FontWeight.w600, color: texto, height: 1.2),
      headlineSmall: GoogleFonts.fraunces(
        fontSize: 21, fontWeight: FontWeight.w600, color: texto),
      titleLarge: GoogleFonts.manrope(
        fontSize: 18, fontWeight: FontWeight.w700, color: texto),
      titleMedium: GoogleFonts.manrope(
        fontSize: 16, fontWeight: FontWeight.w600, color: texto),
      bodyLarge: GoogleFonts.manrope(
        fontSize: 17, height: 1.55, color: texto, fontWeight: FontWeight.w400),
      bodyMedium: GoogleFonts.manrope(
        fontSize: 15.5, height: 1.5, color: tintaSuave),
      labelLarge: GoogleFonts.manrope(
        fontSize: 15, fontWeight: FontWeight.w700),
    );

    final scheme = (oscuro
            ? const ColorScheme.dark()
            : const ColorScheme.light())
        .copyWith(
      primary: oro,
      onPrimary: oscuro ? Colors.black : Colors.white,
      secondary: QoriColors.verde,
      surface: surf,
      onSurface: texto,
      surfaceContainerHighest:
          oscuro ? const Color(0xFF272117) : QoriColors.marfil2,
    );

    return base.copyWith(
      scaffoldBackgroundColor: fondo,
      colorScheme: scheme,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      dividerTheme: DividerThemeData(
        color: texto.withValues(alpha: altoContraste ? 0.9 : 0.10),
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        foregroundColor: texto,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: surf,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: texto.withValues(alpha: altoContraste ? 0.9 : 0.08),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: oro,
          foregroundColor: oscuro ? Colors.black : Colors.white,
          minimumSize: const Size(64, 56),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: texto,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: texto.withValues(alpha: 0.22), width: 1.4),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surf,
        indicatorColor: oro.withValues(alpha: 0.18),
        height: 74,
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? oro : tintaSuave)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: oscuro ? const Color(0xFF211C15) : QoriColors.marfil2,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: oro, width: 2),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? oro : null),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? oro.withValues(alpha: 0.4)
                : null),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: oro,
        thumbColor: oro,
        inactiveTrackColor: oro.withValues(alpha: 0.2),
      ),
    );
  }
}
