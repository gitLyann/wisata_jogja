/// Data "ingin dikunjungi" milik satu pengguna untuk satu destinasi.
class WishlistItem {
  final String destinationId;
  final bool visited;
  final String note;
  final int plannedAt; // millis; 0 = belum ada rencana
  final int addedAt;

  const WishlistItem({
    required this.destinationId,
    this.visited = false,
    this.note = '',
    this.plannedAt = 0,
    this.addedAt = 0,
  });

  factory WishlistItem.fromJson(Map<String, dynamic> json, {required String id}) {
    return WishlistItem(
      destinationId: id,
      visited: json['visited'] == true,
      note: json['note']?.toString() ?? '',
      plannedAt: (json['plannedAt'] as num?)?.toInt() ?? 0,
      addedAt: (json['addedAt'] as num?)?.toInt() ?? 0,
    );
  }

  /// Membaca wishlist dari dokumen users/{uid}: map `wishlistItems`
  /// (format baru) + array `wishlist` (format lama, id saja).
  static Map<String, WishlistItem> mapFromUserDoc(Map<String, dynamic> data) {
    final result = <String, WishlistItem>{};
    final map = data['wishlistItems'];
    if (map is Map) {
      map.forEach((k, v) {
        if (v is Map) {
          result[k.toString()] =
              WishlistItem.fromJson(Map<String, dynamic>.from(v), id: k.toString());
        }
      });
    }
    final legacy = data['wishlist'];
    if (legacy is List) {
      for (final e in legacy) {
        final id = e.toString();
        result.putIfAbsent(id, () => WishlistItem(destinationId: id));
      }
    }
    return result;
  }

  Map<String, dynamic> toMap() => {
        'visited': visited,
        'note': note,
        'plannedAt': plannedAt,
        'addedAt': addedAt,
      };

  WishlistItem copyWith({bool? visited, String? note, int? plannedAt}) {
    return WishlistItem(
      destinationId: destinationId,
      visited: visited ?? this.visited,
      note: note ?? this.note,
      plannedAt: plannedAt ?? this.plannedAt,
      addedAt: addedAt,
    );
  }
}
