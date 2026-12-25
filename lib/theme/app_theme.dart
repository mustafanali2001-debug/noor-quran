import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppThemeMode { mushaf, light, dark }

class AppThemeColors {
  final Color scaffoldBg;
  final Color surfaceBg;
  final Color subtleBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSoft;
  final Color gold;
  final Color goldSoft;
  final Color border;
  final Color ayahHighlight;
  final Brightness brightness;

  const AppThemeColors({
    required this.scaffoldBg,
    required this.surfaceBg,
    required this.subtleBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSoft,
    required this.gold,
    required this.goldSoft,
    required this.border,
    required this.ayahHighlight,
    required this.brightness,
  });

  static AppThemeColors of(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return const AppThemeColors(
          scaffoldBg: Color(0xFFF8FAFC),
          surfaceBg: Color(0xFFFFFFFF),
          subtleBg: Color(0xFFF1F5F9),
          textPrimary: Color(0xFF0F172A),
          textSecondary: Color(0xFF475569),
          accent: Color(0xFF0F766E),
          accentSoft: Color(0xFFCCFBF1),
          gold: Color(0xFFB45309),
          goldSoft: Color(0xFFFEF3C7),
          border: Color(0xFFE2E8F0),
          ayahHighlight: Color(0xFFF0FDFA),
          brightness: Brightness.light,
        );
      case AppThemeMode.dark:
        return const AppThemeColors(
          scaffoldBg: Color(0xFF0E1513),
          surfaceBg: Color(0xFF141F1C),
          subtleBg: Color(0xFF1E2E29),
          textPrimary: Color(0xFFECE7DC),
          textSecondary: Color(0xFF9DB0A7),
          accent: Color(0xFF34D399),
          accentSoft: Color(0xFF133529),
          gold: Color(0xFFD4AF5A),
          goldSoft: Color(0xFF2D2617),
          border: Color(0xFF253832),
          ayahHighlight: Color(0xFF19322A),
          brightness: Brightness.dark,
        );
      case AppThemeMode.mushaf:
        return const AppThemeColors(
          scaffoldBg: Color(0xFFF6F1E7),
          surfaceBg: Color(0xFFFCF9F2),
          subtleBg: Color(0xFFEFE7D8),
          textPrimary: Color(0xFF1D2A24),
          textSecondary: Color(0xFF53645B),
          accent: Color(0xFF1B5E43),
          accentSoft: Color(0xFFE3F0EA),
          gold: Color(0xFF8F6520),
          goldSoft: Color(0xFFF4E9D3),
          border: Color(0xFFE5DCCB),
          ayahHighlight: Color(0xFFEAF4EE),
          brightness: Brightness.light,
        );
    }
  }

  ThemeData toThemeData() {
    final base = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: scaffoldBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: brightness,
        primary: accent,
        surface: surfaceBg,
      ),
      textTheme: GoogleFonts.tajawalTextTheme(base.textTheme).apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceBg,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surfaceBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      dividerColor: border,
    );
  }
}

TextStyle quranTextStyle(double fontSize, Color color) {
  return GoogleFonts.amiri(
    fontSize: fontSize,
    height: 2.15,
    color: color,
    fontWeight: FontWeight.w400,
  );
}

String toArabicDigits(Object input) {
  const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
  const eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  var out = input.toString();
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll(western[i], eastern[i]);
  }
  return out;
}

String normalizeArabic(String input) {
  return input
      .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
      .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

String sanitizeArabicHeader(String input) {
  return input.replaceAll('\u0671', 'ا');
}
