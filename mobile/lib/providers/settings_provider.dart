import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FontScaleOption {
  final String label;
  final double scale;

  const FontScaleOption(this.label, this.scale);
}

class SettingsProvider extends ChangeNotifier {
  static const String _themeKey = 'fixkampus_theme_mode';
  static const String _fontScaleKey = 'fixkampus_font_scale';

  static const List<FontScaleOption> fontOptions = [
    FontScaleOption('Kecil', 0.90),
    FontScaleOption('Normal', 1.00),
    FontScaleOption('Besar', 1.12),
    FontScaleOption('Ekstra', 1.24),
  ];

  ThemeMode _themeMode = ThemeMode.light;
  double _fontScale = 1.00;

  ThemeMode get themeMode => _themeMode;
  double get fontScale => _fontScale;

  String get themeLabel => switch (_themeMode) {
        ThemeMode.light => 'Terang',
        ThemeMode.dark => 'Gelap',
        ThemeMode.system => 'Sistem',
      };

  String get fontScaleLabel {
    for (final opt in fontOptions) {
      if ((opt.scale - _fontScale).abs() < 0.02) return opt.label;
    }
    return '${(_fontScale * 100).round()}%';
  }

  bool resolveDark(Brightness platformBrightness) {
    return switch (_themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => platformBrightness == Brightness.dark,
    };
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(_themeKey);
    _themeMode = switch (savedTheme) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final savedScale = prefs.getDouble(_fontScaleKey);
    if (savedScale != null && savedScale >= 0.85 && savedScale <= 1.35) {
      _fontScale = savedScale;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final val = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    await prefs.setString(_themeKey, val);
  }

  Future<void> setFontScale(double scale) async {
    final clamped = scale.clamp(0.85, 1.30);
    if ((_fontScale - clamped).abs() < 0.005) return;
    _fontScale = clamped;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontScaleKey, clamped);
  }
}
