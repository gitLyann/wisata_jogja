/// Profil pengguna yang disimpan di Cloud Firestore (koleksi `users`).
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final int createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    required this.createdAt,
  });

  factory AppUser.fromMap(Map<String, dynamic> m, {required String uid}) {
    return AppUser(
      uid: uid,
      name: m['name']?.toString() ?? '',
      email: m['email']?.toString() ?? '',
      phone: m['phone']?.toString() ?? '',
      createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'createdAt': createdAt,
      };
}
