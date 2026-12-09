import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the dark-mode choice with SharedPreferences (a small key-value
/// notebook that stays after the app closes) and tells MaterialApp to rebuild.
class ThemeController {
  static const _key = 'dark_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  /// Call once in main() before runApp so the saved choice is applied at start.
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    mode.value = (prefs.getBool(_key) ?? false) ? ThemeMode.dark : ThemeMode.light;
  }

  static bool get isDark => mode.value == ThemeMode.dark;

  static Future<void> setDark(bool on) async {
    mode.value = on ? ThemeMode.dark : ThemeMode.light; // apply now
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, on); // save it
  }
}
