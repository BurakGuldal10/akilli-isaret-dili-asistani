import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Ayarlar ekranından seçilebilen canlı, cafcaflı vurgu paletleri
enum AppAccent {
  cosmic(
    'Kozmik AI',
    Color(0xFF7C3AED),
    Color(0xFF06B6D4),
    Color(0xFFEDE9FE),
    Color(0xFFA78BFA),
    Color(0xFF22D3EE),
    Color(0xFF231942),
  ),
  sunset(
    'Gün Batımı',
    Color(0xFFFF4757),
    Color(0xFFFF9F1A),
    Color(0xFFFFE4E6),
    Color(0xFFFF6B81),
    Color(0xFFFFBE76),
    Color(0xFF3B151E),
  ),
  ocean(
    'Okyanus',
    Color(0xFF00B894),
    Color(0xFF0984E3),
    Color(0xFFD1FAE5),
    Color(0xFF2ED573),
    Color(0xFF38BDF8),
    Color(0xFF0F2E2C),
  ),
  neon(
    'Neon Fuşya',
    Color(0xFF4F46E5),
    Color(0xFFEC4899),
    Color(0xFFFCE7F3),
    Color(0xFF818CF8),
    Color(0xFFF472B6),
    Color(0xFF2B1638),
  ),
  aurora(
    'Aurora',
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFE0F2FE),
    Color(0xFF38BDF8),
    Color(0xFF34D399),
    Color(0xFF0F293A),
  );

  final String label;
  final Color light;
  final Color lightSecondary;
  final Color lightSoft;
  final Color dark;
  final Color darkSecondary;
  final Color darkSoft;

  const AppAccent(
    this.label,
    this.light,
    this.lightSecondary,
    this.lightSoft,
    this.dark,
    this.darkSecondary,
    this.darkSoft,
  );
}

/// Uygulamanın canlı gradyan destekli açık/koyu tema paleti
class AppPalette {
  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color text;
  final Color muted;
  final Color accent;
  final Color accentSecondary;
  final Color accentSoft;
  final Color accentSecondarySoft;
  final Color accentText;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color panelBg;
  final Color panelBorder;
  final Color cameraBg;
  final Color glow;
  final Color glowSecondary;

  const AppPalette({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accentSecondary,
    required this.accentSoft,
    required this.accentSecondarySoft,
    required this.accentText,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.panelBg,
    required this.panelBorder,
    required this.cameraBg,
    required this.glow,
    required this.glowSecondary,
  });

  LinearGradient get primaryGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, accentSecondary],
      );

  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: accent.withValues(alpha: 0.10),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];

  factory AppPalette.of({required bool isDark, required AppAccent accent}) {
    if (isDark) {
      return AppPalette(
        isDark: true,
        background: const Color(0xFF0B0E17),
        surface: const Color(0xFF141928),
        surfaceAlt: const Color(0xFF1E2538),
        border: const Color(0xFF283149),
        text: const Color(0xFFF8FAFC),
        muted: const Color(0xFF94A3B8),
        accent: accent.dark,
        accentSecondary: accent.darkSecondary,
        accentSoft: accent.darkSoft,
        accentSecondarySoft:
            Color.lerp(const Color(0xFF141928), accent.darkSecondary, 0.22)!,
        accentText: const Color(0xFF090D16),
        success: const Color(0xFF34D399),
        successSoft: const Color(0xFF102A25),
        warning: const Color(0xFFFBBF24),
        warningSoft: const Color(0xFF2E2311),
        danger: const Color(0xFFFF6B81),
        dangerSoft: const Color(0xFF3B1722),
        panelBg: const Color(0xFF141928),
        panelBorder: const Color(0xFF283149),
        cameraBg: const Color(0xFF070A12),
        glow: accent.dark.withValues(alpha: 0.25),
        glowSecondary: accent.darkSecondary.withValues(alpha: 0.20),
      );
    }
    return AppPalette(
      isDark: false,
      background: const Color(0xFFF4F6FB),
      surface: const Color(0xFFFFFFFF),
      surfaceAlt: const Color(0xFFE9EDF7),
      border: const Color(0xFFE0E6F3),
      text: const Color(0xFF111827),
      muted: const Color(0xFF64748B),
      accent: accent.light,
      accentSecondary: accent.lightSecondary,
      accentSoft: accent.lightSoft,
      accentSecondarySoft:
          Color.lerp(const Color(0xFFFFFFFF), accent.lightSecondary, 0.16)!,
      accentText: const Color(0xFFFFFFFF),
      success: const Color(0xFF059669),
      successSoft: const Color(0xFFD1FAE5),
      warning: const Color(0xFFD97706),
      warningSoft: const Color(0xFFFEF3C7),
      danger: const Color(0xFFE11D48),
      dangerSoft: const Color(0xFFFFE4E6),
      panelBg: const Color(0xFFFFFFFF),
      panelBorder: const Color(0xFFE0E6F3),
      cameraBg: const Color(0xFF0B0F1A),
      glow: accent.light.withValues(alpha: 0.18),
      glowSecondary: accent.lightSecondary.withValues(alpha: 0.16),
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
        secondary: palette.accentSecondary,
        onSecondary: Colors.white,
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
