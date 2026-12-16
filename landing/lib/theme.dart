import 'package:flutter/material.dart';

class LandingTheme {
  static const accent = Color(0xFF5B8DEF);
  static const plum = Color(0xFF8B5CF6);
  static const success = Color(0xFF34C77B);
  static const danger = Color(0xFFE15B64);

  static ThemeData light() {
    final scheme = ColorScheme.light(
      primary: accent,
      secondary: plum,
      surface: Colors.white,
      error: danger,
      onPrimary: Colors.white,
      onSurface: const Color(0xFF1A1D23),
    );
    return base(scheme).copyWith(
      scaffoldBackgroundColor: const Color(0xFFF4F5F7),
      cardColor: Colors.white,
      dividerColor: const Color(0xFFE3E6EB),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.dark(
      primary: accent,
      secondary: plum,
      surface: const Color(0xFF141922),
      error: danger,
      onPrimary: Colors.white,
      onSurface: const Color(0xFFE8EAED),
    );
    return base(scheme).copyWith(
      scaffoldBackgroundColor: const Color(0xFF0C0F14),
      cardColor: const Color(0xFF1A2029),
      dividerColor: const Color(0xFF262E3B),
    );
  }

  static ThemeData oled() {
    final scheme = ColorScheme.dark(
      primary: accent,
      secondary: plum,
      surface: const Color(0xFF0A0D12),
      error: danger,
      onPrimary: Colors.white,
      onSurface: const Color(0xFFE8EAED),
    );
    return base(scheme).copyWith(
      scaffoldBackgroundColor: Colors.black,
      cardColor: const Color(0xFF12161D),
      dividerColor: const Color(0xFF2A323E),
    );
  }

  static ThemeData base(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
