import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ayarlar ekranından seçilebilen vurgu rengi seçenekleri
enum AppAccent {
  sage('Adaçayı', Color(0xFF2E6F5E), Color(0xFFE6F0EC), Color(0xFF5EEAD4), Color(0xFF163834)),
  indigo('İndigo', Color(0xFF3B5BDB), Color(0xFFEDF2FF), Color(0xFF818CF8), Color(0xFF1E2448)),
  terracotta('Toprak', Color(0xFFC05621), Color(0xFFFDECE3), Color(0xFFF6AD55), Color(0xFF3B2514)),
  plum('Mürdüm', Color(0xFF6B46C1), Color(0xFFF3EBFF), Color(0xFFB794F4), Color(0xFF2A1D45)),
  slate('Taş Gri', Color(0xFF475569), Color(0xFFE2E8F0), Color(0xFF94A3B8), Color(0xFF1E293B));

  final String label;
  final Color light;
  final Color lightSoft;
  final Color dark;
  final Color darkSoft;

  const AppAccent(
    this.label,
    this.light,
    this.lightSoft,
    this.dark,
    this.darkSoft,
  );
}

/// Uygulamanın sade ve göz yormayan açık/koyu tema paleti
class AppPalette {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color accentSoft;
  final Color accentText;
  final Color danger;
  final Color dangerSoft;
  final Color cameraBg;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accentSoft,
    required this.accentText,
    required this.danger,
    required this.dangerSoft,
    required this.cameraBg,
  });

  factory AppPalette.of({required bool isDark, required AppAccent accent}) {
    if (isDark) {
      return AppPalette(
        background: const Color(0xFF121619),
        surface: const Color(0xFF1C2226),
        surfaceAlt: const Color(0xFF272F35),
        border: const Color(0xFF2D363D),
        text: const Color(0xFFE2E8F0),
        muted: const Color(0xFF94A3B8),
        accent: accent.dark,
        accentSoft: accent.darkSoft,
        accentText: const Color(0xFF0F172A),
        danger: const Color(0xFFF87171),
        dangerSoft: const Color(0xFF3B1B1B),
        cameraBg: const Color(0xFF0B0E10),
      );
    }
    return AppPalette(
      background: const Color(0xFFF7F6F2),
      surface: const Color(0xFFFFFFFF),
      surfaceAlt: const Color(0xFFEFECE6),
      border: const Color(0xFFE5E1D8),
      text: const Color(0xFF1E2421),
      muted: const Color(0xFF68736D),
      accent: accent.light,
      accentSoft: accent.lightSoft,
      accentText: const Color(0xFFFFFFFF),
      danger: const Color(0xFFC94A4A),
      dangerSoft: const Color(0xFFFDECEC),
      cameraBg: const Color(0xFF1B221F),
    );
  }
}

class AppTheme {
  static ThemeData buildTheme({required bool isDark, required AppAccent accent}) {
    final palette = AppPalette.of(isDark: isDark, accent: accent);
    final baseTextTheme = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: palette.background,
      colorScheme: ColorScheme(
        brightness: isDark ? Brightness.dark : Brightness.light,
        primary: palette.accent,
        onPrimary: palette.accentText,
        secondary: palette.accentSoft,
        onSecondary: palette.accent,
        error: palette.danger,
        onError: Colors.white,
        surface: palette.surface,
        onSurface: palette.text,
      ),
      textTheme: GoogleFonts.interTextTheme(baseTextTheme).apply(
        bodyColor: palette.text,
        displayColor: palette.text,
      ),
      dividerColor: palette.border,
    );
  }
}
