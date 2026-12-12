import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service;
  StreamSubscription<User?>? _sub;

  User? _user;
  AppUser? _profile;
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  AuthProvider({AuthService? service}) : _service = service ?? AuthService() {
    _sub = _service.authChanges.listen(_onAuthChanged);
  }

  User? get user => _user;
  AppUser? get profile => _profile;
  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get error => _error;
  bool get isAdmin => _profile?.isAdmin ?? false;

  String get displayName {
    final n = _profile?.name ?? _user?.displayName;
    if (n != null && n.trim().isNotEmpty) return n;
    return _user?.email ?? 'Pengguna';
  }

  Future<void> _onAuthChanged(User? u) async {
    _user = u;
    if (u != null) {
      try {
        _profile = await _service.fetchProfile(u.uid);
      } catch (_) {
        // profil bisa saja belum ada / offline; abaikan
      }
    } else {
      _profile = null;
    }
    _initialized = true;
    notifyListeners();
  }

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _error = null;
    try {
      await _service.login(email, password);
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapError(e.code);
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String phone = '',
    String gender = '',
    int birthDate = 0,
    String favoriteCategory = '',
    bool newsletter = false,
  }) async {
    _setLoading(true);
    _error = null;
    try {
      await _service.register(
        name: name,
        email: email,
        password: password,
        phone: phone,
        gender: gender,
        birthDate: birthDate,
        favoriteCategory: favoriteCategory,
        newsletter: newsletter,
      );
      await refreshProfile();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapError(e.code);
      return false;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() => _service.logout();

  Future<void> refreshProfile() async {
    final u = _service.currentUser;
    if (u == null) return;
    try {
      _profile = await _service.fetchProfile(u.uid);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updateProfile(String name, String phone) async {
    final u = _user;
    if (u == null) return false;
    try {
      await _service.updateProfile(u.uid, name: name, phone: phone);
      await refreshProfile();
      return true;
    } catch (e) {
      _error = 'Gagal menyimpan profil: $e';
      notifyListeners();
      return false;
    }
  }

  /// Kirim email reset sandi. Mengembalikan null bila sukses, atau pesan error.
  /// Email yang tidak terdaftar sengaja diperlakukan sama dengan sukses
  /// (pesan netral) agar daftar email pengguna tidak bisa ditebak.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _service.sendPasswordReset(email);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return null;
      return _mapError(e.code);
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  /// Ubah sandi (pengguna login). Mengembalikan null bila sukses, atau pesan error.
  Future<String?> changePassword(String currentPassword, String newPassword) async {
    try {
      await _service.changePassword(
          currentPassword: currentPassword, newPassword: newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'Kata sandi lama salah.';
        case 'weak-password':
          return 'Kata sandi baru terlalu lemah.';
        case 'requires-recent-login':
          return 'Sesi sudah terlalu lama. Silakan keluar lalu masuk kembali.';
        case 'network-request-failed':
          return 'Tidak ada koneksi internet.';
        case 'too-many-requests':
          return 'Terlalu banyak percobaan. Coba lagi nanti.';
        default:
          return 'Gagal mengubah sandi (${e.code}).';
      }
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  String _mapError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (min. 6 karakter).';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      default:
        return 'Autentikasi gagal ($code).';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
