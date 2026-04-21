import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Token màu theo bản Stitch `trang_ch_phim_m_i/code.html` (primary #8c5000, surface #fbf9f8).
abstract final class AppTheme {
  static const Color primary = Color(0xFF8C5000);
  static const Color primaryContainer = Color(0xFFFF9601);
  static const Color surface = Color(0xFFFBF9F8);
  static const Color surfaceContainer = Color(0xFFF0EDED);
  static const Color onSurface = Color(0xFF1B1C1C);
  static const Color onSurfaceVariant = Color(0xFF554334);
  static const Color outlineVariant = Color(0xFFDBC2AD);

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        surface: surface,
        primary: primary,
        onPrimary: Colors.white,
        secondary: const Color(0xFF875130),
      ),
      scaffoldBackgroundColor: surface,
    );

    final text = GoogleFonts.beVietnamProTextTheme(base.textTheme).apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: surface.withValues(alpha: 0.92),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.beVietnamPro(
          fontWeight: FontWeight.w900,
          fontSize: 18,
          color: onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceContainer,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static TextStyle labelSm() => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: onSurfaceVariant,
      );
}
