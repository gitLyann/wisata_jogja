import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/wishlist_item.dart';

/// SharedPreferences untuk pengaturan ringan (Job 10).
class PrefsService {
  PrefsService._();

  static const _kTheme = 'theme_mode';
  static const _kView = 'view_mode';
  static const _kEmail = 'remembered_email';
  static const _kReminders = 'reminders_enabled';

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

  static Future<bool> getReminders() async {
    final p = await _p;
    return p.getBool(_kReminders) ?? false;
  }

  static Future<void> setReminders(bool v) async {
    final p = await _p;
    await p.setBool(_kReminders, v);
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

  // Salinan lokal wishlist (JSON) agar tetap tampil saat offline.
  static Future<Map<String, WishlistItem>> getWishlist(String uid) async {
    final p = await _p;
    final raw = p.getString('wishlist_items_$uid');
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, WishlistItem>{};
      decoded.forEach((id, v) {
        if (v is Map) {
          result[id] = WishlistItem.fromJson(Map<String, dynamic>.from(v), id: id);
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveWishlist(String uid, Map<String, WishlistItem> items) async {
    final p = await _p;
    final map = items.map((id, w) => MapEntry(id, w.toMap()));
    await p.setString('wishlist_items_$uid', jsonEncode(map));
  }
}
