import 'package:flutter/material.dart';
import '../services/prefs_service.dart';

/// Pengaturan aplikasi (tema, mode tampilan, pengingat) -> SharedPreferences.
class SettingsProvider extends ChangeNotifier {
  String _theme = 'system';
  String _viewMode = 'grid';
  bool _reminders = false;

  bool get remindersOn => _reminders;

  String get themeKey => _theme;
  bool get isGrid => _viewMode == 'grid';

  ThemeMode get themeMode {
    switch (_theme) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> load() async {
    _theme = await PrefsService.getThemeMode();
    _viewMode = await PrefsService.getViewMode();
    _reminders = await PrefsService.getReminders();
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    _theme = mode == ThemeMode.light ? 'light' : mode == ThemeMode.dark ? 'dark' : 'system';
    notifyListeners();
    await PrefsService.setThemeMode(_theme);
  }

  Future<void> setReminders(bool on) async {
    _reminders = on;
    notifyListeners();
    await PrefsService.setReminders(on);
  }

  Future<void> setGrid(bool grid) async {
    _viewMode = grid ? 'grid' : 'list';
    notifyListeners();
    await PrefsService.setViewMode(_viewMode);
  }
}
