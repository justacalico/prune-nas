import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

enum LandingThemeChoice { system, light, dark, oled }

class LandingController extends ChangeNotifier {
  LandingThemeChoice themeChoice = LandingThemeChoice.system;
  Locale? locale;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeChoice = LandingThemeChoice.values.byName(prefs.getString('landing_theme') ?? 'system');
    final code = prefs.getString('landing_language');
    if (code != null && code.isNotEmpty) {
      final parts = code.split('_');
      locale = Locale(parts.first, parts.length > 1 ? parts[1] : null);
    }
    notifyListeners();
  }

  Future<void> setTheme(LandingThemeChoice choice) async {
    themeChoice = choice;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('landing_theme', choice.name);
  }

  Future<void> setLocale(Locale? next) async {
    locale = next;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (next == null) {
      await prefs.remove('landing_language');
    } else {
      final code = next.countryCode == null ? next.languageCode : '${next.languageCode}_${next.countryCode}';
      await prefs.setString('landing_language', code);
    }
  }

  ThemeMode get themeMode => switch (themeChoice) {
        LandingThemeChoice.system => ThemeMode.system,
        LandingThemeChoice.light => ThemeMode.light,
        LandingThemeChoice.dark || LandingThemeChoice.oled => ThemeMode.dark,
      };

  ThemeData get darkTheme => themeChoice == LandingThemeChoice.oled ? LandingTheme.oled() : LandingTheme.dark();
}
