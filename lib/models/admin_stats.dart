import 'destination.dart';
import 'event_item.dart';
import 'wishlist_item.dart';

/// Ringkasan satu akun untuk dashboard admin (dari dokumen users/{uid}).
class UserSummary {
  final String uid;
  final String name;
  final String email;
  final String role;
  final int createdAt;
  final Map<String, WishlistItem> wishlist;

  const UserSummary({
    required this.uid,
    required this.name,
    required this.email,
    this.role = 'user',
    this.createdAt = 0,
    this.wishlist = const {},
  });

  bool get isAdmin => role == 'admin';

  factory UserSummary.fromMap(Map<String, dynamic> m, {required String uid}) {
    return UserSummary(
      uid: uid,
      name: m['name']?.toString() ?? '',
      email: m['email']?.toString() ?? '',
      role: m['role']?.toString() ?? 'user',
      createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
      wishlist: WishlistItem.mapFromUserDoc(m),
    );
  }
}

/// Destinasi + angka (jumlah wishlist / kunjungan).
class RankedDestination {
  final Destination destination;
  final int count;
  const RankedDestination(this.destination, this.count);
}

/// Statistik dashboard admin, dihitung dari data yang sudah dimuat.
/// [users] null = data pengguna gagal/belum dimuat (bagian pengguna disembunyikan).
class AdminStats {
  final int destinationCount;
  final int totalReviews;
  final double averageRating; // rata-rata destinasi yang sudah punya ulasan
  final int unreviewedCount;
  final int freeCount;
  final int averagePaidPrice;
  final Map<String, int> perCategory; // urutan mengikuti [categories]
  final List<Destination> topRated;
  final List<Destination> mostReviewed;
  final List<Destination> needsAttention; // belum ada ulasan / tanpa gambar
  final int eventCount;
  final int upcomingEventCount;

  final int? userCount;
  final int? adminCount;
  final int? newUsersLast7Days;
  final List<RankedDestination> mostWishlisted;
  final List<RankedDestination> mostVisited;
  final List<UserSummary> newestUsers;

  const AdminStats({
    required this.destinationCount,
    required this.totalReviews,
    required this.averageRating,
    required this.unreviewedCount,
    required this.freeCount,
    required this.averagePaidPrice,
    required this.perCategory,
    required this.topRated,
    required this.mostReviewed,
    required this.needsAttention,
    required this.eventCount,
    required this.upcomingEventCount,
    this.userCount,
    this.adminCount,
    this.newUsersLast7Days,
    this.mostWishlisted = const [],
    this.mostVisited = const [],
    this.newestUsers = const [],
  });

  static const int topN = 5;

  factory AdminStats.compute({
    required List<Destination> destinations,
    required List<EventItem> events,
    required List<String> categories,
    List<UserSummary>? users,
    DateTime? now,
  }) {
    final n = now ?? DateTime.now();

    // --- Destinasi & ulasan ---
    final reviewed = destinations.where((d) => d.reviewCount > 0).toList();
    final totalReviews = destinations.fold<int>(0, (s, d) => s + d.reviewCount);
    final avgRating = reviewed.isEmpty
        ? 0.0
        : reviewed.fold<double>(0, (s, d) => s + d.rating) / reviewed.length;

    final perCategory = <String, int>{for (final c in categories) c: 0};
    for (final d in destinations) {
      perCategory[d.category] = (perCategory[d.category] ?? 0) + 1;
    }

    final paid = destinations.where((d) => d.ticketPrice > 0).toList();
    final avgPaid =
        paid.isEmpty ? 0 : (paid.fold<int>(0, (s, d) => s + d.ticketPrice) / paid.length).round();

    final topRated = [...reviewed]..sort((a, b) {
        final c = b.rating.compareTo(a.rating);
        return c != 0 ? c : b.reviewCount.compareTo(a.reviewCount);
      });
    final mostReviewed = [...reviewed]..sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
    final attention =
        destinations.where((d) => d.reviewCount == 0 || d.imageUrl.trim().isEmpty).toList();

    // --- Event ---
    final startOfToday = DateTime(n.year, n.month, n.day).millisecondsSinceEpoch;
    final upcoming = events.where((e) => e.lastDay >= startOfToday).length;

    if (users == null) {
      return AdminStats(
        destinationCount: destinations.length,
        totalReviews: totalReviews,
        averageRating: avgRating,
        unreviewedCount: destinations.length - reviewed.length,
        freeCount: destinations.length - paid.length,
        averagePaidPrice: avgPaid,
        perCategory: perCategory,
        topRated: topRated.take(topN).toList(),
        mostReviewed: mostReviewed.take(topN).toList(),
        needsAttention: attention,
        eventCount: events.length,
        upcomingEventCount: upcoming,
      );
    }

    // --- Pengguna & minat (wishlist) ---
    final byId = {for (final d in destinations) d.id: d};
    final wishCount = <String, int>{};
    final visitCount = <String, int>{};
    for (final u in users) {
      u.wishlist.forEach((id, w) {
        if (!byId.containsKey(id)) return; // destinasi sudah dihapus
        wishCount[id] = (wishCount[id] ?? 0) + 1;
        if (w.visited) visitCount[id] = (visitCount[id] ?? 0) + 1;
      });
    }
    List<RankedDestination> rank(Map<String, int> m) {
      final list = m.entries.map((e) => RankedDestination(byId[e.key]!, e.value)).toList()
        ..sort((a, b) {
          final c = b.count.compareTo(a.count);
          return c != 0 ? c : a.destination.name.compareTo(b.destination.name);
        });
      return list.take(topN).toList();
    }

    final weekAgo = n.subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    final newest = [...users]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return AdminStats(
      destinationCount: destinations.length,
      totalReviews: totalReviews,
      averageRating: avgRating,
      unreviewedCount: destinations.length - reviewed.length,
      freeCount: destinations.length - paid.length,
      averagePaidPrice: avgPaid,
      perCategory: perCategory,
      topRated: topRated.take(topN).toList(),
      mostReviewed: mostReviewed.take(topN).toList(),
      needsAttention: attention,
      eventCount: events.length,
      upcomingEventCount: upcoming,
      userCount: users.length,
      adminCount: users.where((u) => u.isAdmin).length,
      newUsersLast7Days: users.where((u) => u.createdAt >= weekAgo).length,
      mostWishlisted: rank(wishCount),
      mostVisited: rank(visitCount),
      newestUsers: newest.take(topN).toList(),
    );
  }
}
