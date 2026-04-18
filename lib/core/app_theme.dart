import 'package:flutter/material.dart';

/// Central place for colors + typography so overlays stay consistent with
/// the Flame rendering. Keep this file free of Flame imports so it can be
/// used anywhere (widgets, tests, previews).
class AppTheme {
  static const Color accent = Color(0xFFFFC107);
  static const Color danger = Color(0xFFE53935);
  static const Color success = Color(0xFF43A047);
  static const Color panel = Color(0xCC101418);
  static const Color panelBorder = Color(0xFF2A2F36);

  static ThemeData dark() {
    const base = ColorScheme.dark(
      primary: accent,
      secondary: success,
      error: danger,
      surface: panel,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: Colors.black,
      fontFamily: 'Urbanist',
      textTheme: const TextTheme(
        // Speedometer digits, gear indicators, etc.
        displayLarge: TextStyle(
          fontFamily: 'DigitalDash',
          fontSize: 56,
          color: Colors.white,
          letterSpacing: 2,
        ),
        titleMedium: TextStyle(
          fontFamily: 'Urbanist',
          fontWeight: FontWeight.w700,
          fontSize: 16,
          color: Colors.white,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'Urbanist',
          fontSize: 14,
          color: Colors.white70,
        ),
      ),
    );
  }
}
