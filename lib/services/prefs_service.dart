import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences untuk pengaturan ringan (Job 10).
class PrefsService {
  PrefsService._();

  static const _kTheme = 'theme_mode';
  static const _kView = 'view_mode';
  static const _kEmail = 'remembered_email';

  static Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  static Future<String> getThemeMode() async {
    final p = await _p;
    return p.getString(_kTheme) ?? 'system';
  }

  static Future<void> setThemeMode(String v) async {
    final p = await _p;
    await p.setString(_kTheme, v);
  }

  /// 'grid' atau 'list'
  static Future<String> getViewMode() async {
    final p = await _p;
    return p.getString(_kView) ?? 'grid';
  }

  static Future<void> setViewMode(String v) async {
    final p = await _p;
    await p.setString(_kView, v);
  }

  static Future<String?> getRememberedEmail() async {
    final p = await _p;
    return p.getString(_kEmail);
  }

  static Future<void> setRememberedEmail(String? email) async {
    final p = await _p;
    if (email == null || email.isEmpty) {
      await p.remove(_kEmail);
    } else {
      await p.setString(_kEmail, email);
    }
  }

  // Salinan lokal wishlist agar tetap tampil saat offline.
  static Future<Set<String>> getWishlist(String uid) async {
    final p = await _p;
    return (p.getStringList('wishlist_$uid') ?? <String>[]).toSet();
  }

  static Future<void> saveWishlist(String uid, Set<String> ids) async {
    final p = await _p;
    await p.setStringList('wishlist_$uid', ids.toList());
  }
}
