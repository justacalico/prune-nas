import 'package:flutter/material.dart';

class LandingTheme {
  static const accent = Color(0xFF5B8DEF);
  static const plum = Color(0xFF8B5CF6);
  static const success = Color(0xFF34C77B);
  static const danger = Color(0xFFE15B64);

  static ColorScheme scheme(
    Brightness brightness,
    Color surface,
    Color onSurface,
  ) {
    return ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
      primary: accent,
      onPrimary: Colors.white,
      secondary: plum,
      error: danger,
      surface: surface,
    ).copyWith(surface: surface, onSurface: onSurface);
  }

  static ThemeData light() {
    return base(scheme(Brightness.light, Colors.white, const Color(0xFF1A1D23)))
        .copyWith(
          scaffoldBackgroundColor: const Color(0xFFF4F5F7),
          cardColor: Colors.white,
          dividerColor: const Color(0xFFE3E6EB),
        );
  }

  static ThemeData dark() {
    return base(
      scheme(Brightness.dark, const Color(0xFF141922), const Color(0xFFE8EAED)),
    ).copyWith(
      scaffoldBackgroundColor: const Color(0xFF0C0F14),
      cardColor: const Color(0xFF1A2029),
      dividerColor: const Color(0xFF262E3B),
    );
  }

  static ThemeData oled() {
    return base(
      scheme(Brightness.dark, const Color(0xFF0A0D12), const Color(0xFFE8EAED)),
    ).copyWith(
      scaffoldBackgroundColor: Colors.black,
      cardColor: const Color(0xFF12161D),
      dividerColor: const Color(0xFF2A323E),
    );
  }

  static ThemeData base(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      fontFamilyFallback: const ['Noto Sans SC'],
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
