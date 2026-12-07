import 'package:flutter/material.dart';
import '../services/prefs_service.dart';

/// Pengaturan aplikasi (tema & mode tampilan) -> SharedPreferences.
class SettingsProvider extends ChangeNotifier {
  String _theme = 'system';
  String _viewMode = 'grid';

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
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    _theme = mode == ThemeMode.light ? 'light' : mode == ThemeMode.dark ? 'dark' : 'system';
    notifyListeners();
    await PrefsService.setThemeMode(_theme);
  }

  Future<void> setGrid(bool grid) async {
    _viewMode = grid ? 'grid' : 'list';
    notifyListeners();
    await PrefsService.setViewMode(_viewMode);
  }
}
