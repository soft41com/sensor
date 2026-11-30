import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists and cycles between System, Light, and Dark theme modes.
class ThemeController extends ChangeNotifier {
  ThemeController({ThemeMode initialMode = ThemeMode.system})
      : _themeMode = initialMode;

  static const String _storageKey = 'sensor_app_theme_mode';

  ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      final parsed = _fromString(saved);
      if (parsed != _themeMode) {
        _themeMode = parsed;
        notifyListeners();
      }
    } catch (_) {
      // Keep default system mode if preferences are unavailable.
    }
  }

  Future<void> cycle() async {
    final next = switch (_themeMode) {
      ThemeMode.system => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
    };
    await setThemeMode(next);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, _toString(mode));
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  IconData get icon => switch (_themeMode) {
        ThemeMode.system => Icons.brightness_auto_rounded,
        ThemeMode.light => Icons.light_mode_rounded,
        ThemeMode.dark => Icons.dark_mode_rounded,
      };

  String get tooltip => switch (_themeMode) {
        ThemeMode.system => 'Tema: Sistem (değiştirmek için dokun)',
        ThemeMode.light => 'Tema: Açık (değiştirmek için dokun)',
        ThemeMode.dark => 'Tema: Koyu (değiştirmek için dokun)',
      };

  String get shortLabel => switch (_themeMode) {
        ThemeMode.system => 'Sistem',
        ThemeMode.light => 'Açık',
        ThemeMode.dark => 'Koyu',
      };

  static ThemeMode _fromString(String? value) => switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  static String _toString(ThemeMode mode) => switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
}
