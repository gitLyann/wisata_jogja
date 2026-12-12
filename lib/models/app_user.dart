/// Profil pengguna yang disimpan di Cloud Firestore (koleksi `users`).
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // 'user' atau 'admin'
  final String gender;
  final int birthDate; // millis; 0 = belum diisi
  final String favoriteCategory;
  final bool newsletter;
  final int createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = 'user',
    this.gender = '',
    this.birthDate = 0,
    this.favoriteCategory = '',
    this.newsletter = false,
    required this.createdAt,
  });

  bool get isAdmin => role == 'admin';

  factory AppUser.fromMap(Map<String, dynamic> m, {required String uid}) {
    return AppUser(
      uid: uid,
      name: m['name']?.toString() ?? '',
      email: m['email']?.toString() ?? '',
      phone: m['phone']?.toString() ?? '',
      role: m['role']?.toString() ?? 'user',
      gender: m['gender']?.toString() ?? '',
      birthDate: (m['birthDate'] as num?)?.toInt() ?? 0,
      favoriteCategory: m['favoriteCategory']?.toString() ?? '',
      newsletter: m['newsletter'] == true,
      createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'gender': gender,
        'birthDate': birthDate,
        'favoriteCategory': favoriteCategory,
        'newsletter': newsletter,
        'createdAt': createdAt,
      };
}
