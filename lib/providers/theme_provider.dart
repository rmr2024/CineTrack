import 'package:flutter/material.dart';
import '../data/repositories/settings_repository.dart';

class ThemeProvider extends ChangeNotifier {
  final SettingsRepository _repository;
  late ThemeMode _themeMode;

  ThemeProvider(this._repository) {
    final mode = _repository.getThemeMode();
    _themeMode = mode == 'light' ? ThemeMode.light : ThemeMode.dark;
  }

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _repository.setThemeMode(isDark ? 'dark' : 'light');
    notifyListeners();
  }
}
