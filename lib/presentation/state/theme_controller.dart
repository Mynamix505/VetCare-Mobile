import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Вибір теми (світла / темна) з урахуванням системної за замовчуванням.
/// Вибір користувача зберігається в SharedPreferences (на Android – SharedPreferences,
/// у веб-збірці – localStorage) і відновлюється під час наступного запуску.
class ThemeController extends ChangeNotifier {
  ThemeController([this._mode = ThemeMode.system]);

  static const storageKey = 'vetcare.theme_mode';
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  static Future<ThemeController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);
    return ThemeController(ThemeMode.values
        .firstWhere((m) => m.name == saved, orElse: () => ThemeMode.system));
  }

  bool isDark(BuildContext context) =>
      _mode == ThemeMode.dark ||
      (_mode == ThemeMode.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.dark);

  Future<void> toggle(BuildContext context) =>
      setMode(isDark(context) ? ThemeMode.light : ThemeMode.dark);

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, mode.name);
  }
}
