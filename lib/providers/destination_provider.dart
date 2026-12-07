import 'package:flutter/foundation.dart';
import '../data/seed_data.dart';
import '../models/destination.dart';
import '../models/review.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import '../services/prefs_service.dart';
import '../utils/helpers.dart';

/// State lintas halaman: daftar destinasi, filter, wishlist.
/// Sumber utama Firestore, dengan cache lokal SQLite saat offline.
class DestinationProvider extends ChangeNotifier {
  final FirestoreService _remote;
  final LocalDbService _local;

  DestinationProvider({FirestoreService? remote, LocalDbService? local})
      : _remote = remote ?? FirestoreService(),
        _local = local ?? LocalDbService.instance;

  List<Destination> _items = [];
  Set<String> _wishlist = {};
  bool _loading = false;
  bool _usingCache = false;
  String? _error;
  String _query = '';
  String _category = 'Semua';

  List<Destination> get items => _items;
  bool get loading => _loading;
  bool get usingCache => _usingCache;
  String? get error => _error;
  String get category => _category;
  int get wishlistCount => _wishlist.length;

  List<Destination> get filtered {
    final q = _query.trim().toLowerCase();
    return _items.where((d) {
      final okCat = _category == 'Semua' || d.category == _category;
      final okQuery = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.address.toLowerCase().contains(q);
      return okCat && okQuery;
    }).toList();
  }

  List<Destination> get wishlistItems =>
      _items.where((d) => _wishlist.contains(d.id)).toList();

  bool isWishlisted(String id) => _wishlist.contains(id);

  Destination? byId(String id) {
    for (final d in _items) {
      if (d.id == id) return d;
    }
    return null;
  }

  String newId() => _remote.newId();

  void setQuery(String v) {
    _query = v;
    notifyListeners();
  }

  void setCategory(String v) {
    _category = v;
    notifyListeners();
  }

  // ---------- Muat data ----------
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final data = await _remote.fetchDestinations();
      _items = data;
      _usingCache = false;
      await _local.replaceAll(data);
    } catch (e) {
      try {
        final cached = await _local.getAll();
        if (cached.isNotEmpty) {
          _items = cached;
          _usingCache = true;
        } else {
          _error = 'Gagal memuat data: ${friendlyError(e)}';
        }
      } catch (e2) {
        _error = 'Gagal memuat data: ${friendlyError(e2)}';
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ---------- CRUD ----------
  Future<void> save(Destination d) async {
    await _remote.saveDestination(d);
    final idx = _items.indexWhere((e) => e.id == d.id);
    if (idx >= 0) {
      _items[idx] = d;
    } else {
      _items.add(d);
      _items.sort((a, b) => a.name.compareTo(b.name));
    }
    await _local.upsert(d);
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _remote.deleteDestination(id);
    _items.removeWhere((e) => e.id == id);
    _wishlist.remove(id);
    await _local.delete(id);
    notifyListeners();
  }

  Future<void> seed(String uid) async {
    await _remote.seed(SeedData.build(uid));
    await load();
  }

  // ---------- Ulasan ----------
  Stream<List<Review>> reviewsStream(String destId) => _remote.reviewsStream(destId);

  Future<void> addReview(String destId, Review r) async {
    await _remote.addReview(destId, r);
    await _refreshOne(destId);
  }

  Future<void> deleteReview(String destId, String reviewId) async {
    await _remote.deleteReview(destId, reviewId);
    await _refreshOne(destId);
  }

  Future<void> _refreshOne(String id) async {
    final fresh = await _remote.fetchDestination(id);
    if (fresh == null) return;
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx >= 0) _items[idx] = fresh;
    await _local.upsert(fresh);
    notifyListeners();
  }

  // ---------- Wishlist ----------
  Future<void> loadWishlist(String uid) async {
    try {
      _wishlist = await _remote.fetchWishlist(uid);
      await PrefsService.saveWishlist(uid, _wishlist);
    } catch (_) {
      _wishlist = await PrefsService.getWishlist(uid);
    }
    notifyListeners();
  }

  Future<void> toggleWishlist(String uid, String destId) async {
    final add = !_wishlist.contains(destId);
    if (add) {
      _wishlist.add(destId);
    } else {
      _wishlist.remove(destId);
    }
    notifyListeners();
    await PrefsService.saveWishlist(uid, _wishlist);
    try {
      await _remote.setWishlisted(uid, destId, add);
    } catch (e) {
      // rollback bila gagal
      if (add) {
        _wishlist.remove(destId);
      } else {
        _wishlist.add(destId);
      }
      await PrefsService.saveWishlist(uid, _wishlist);
      notifyListeners();
      rethrow;
    }
  }

  void clearUserData() {
    _wishlist = {};
    _query = '';
    _category = 'Semua';
    notifyListeners();
  }

  Future<void> clearCache() => _local.clear();
}
