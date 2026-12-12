import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';

/// Firebase Authentication + profil pengguna di Firestore.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String phone = '',
    String gender = '',
    int birthDate = 0,
    String favoriteCategory = '',
    bool newsletter = false,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    final profile = AppUser(
      uid: user.uid,
      name: name.trim(),
      email: email.trim(),
      phone: phone.trim(),
      gender: gender,
      birthDate: birthDate,
      favoriteCategory: favoriteCategory,
      newsletter: newsletter,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.collection('users').doc(user.uid).set(profile.toMap(), SetOptions(merge: true));
  }

  Future<void> login(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  Future<void> logout() => _auth.signOut();

  /// Mengirim email berisi tautan reset sandi (dikirim oleh Firebase).
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Ubah sandi untuk pengguna yang sedang login (wajib verifikasi sandi lama).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    final credential = EmailAuthProvider.credential(email: email, password: currentPassword);
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  Future<AppUser?> fetchProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    final data = doc.data();
    if (data == null) return null;
    return AppUser.fromMap(data, uid: uid);
  }

  Future<void> updateProfile(String uid, {required String name, required String phone}) async {
    await _db.collection('users').doc(uid).set(
      {'name': name.trim(), 'phone': phone.trim()},
      SetOptions(merge: true),
    );
    await _auth.currentUser?.updateDisplayName(name.trim());
  }
}
