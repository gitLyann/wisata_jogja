import 'package:flutter/foundation.dart';
import '../data/seed_data.dart';
import '../models/destination.dart';
import '../models/review.dart';
import '../models/wishlist_item.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import '../services/location_service.dart';
import '../services/prefs_service.dart';
import '../utils/helpers.dart';

enum SortOption { nameAsc, ratingDesc, priceAsc, nearest }

enum PriceFilter { all, free, upTo15k, from15kTo50k, above50k }

extension SortOptionLabel on SortOption {
  String get label {
    switch (this) {
      case SortOption.nameAsc:
        return 'Nama A-Z';
      case SortOption.ratingDesc:
        return 'Rating tertinggi';
      case SortOption.priceAsc:
        return 'Harga termurah';
      case SortOption.nearest:
        return 'Terdekat dari saya';
    }
  }
}

extension PriceFilterLabel on PriceFilter {
  String get label {
    switch (this) {
      case PriceFilter.all:
        return 'Semua harga';
      case PriceFilter.free:
        return 'Gratis';
      case PriceFilter.upTo15k:
        return 'Sampai Rp 15.000';
      case PriceFilter.from15kTo50k:
        return 'Rp 15.000 - 50.000';
      case PriceFilter.above50k:
        return 'Di atas Rp 50.000';
    }
  }

  bool matches(int price) {
    switch (this) {
      case PriceFilter.all:
        return true;
      case PriceFilter.free:
        return price <= 0;
      case PriceFilter.upTo15k:
        return price > 0 && price <= 15000;
      case PriceFilter.from15kTo50k:
        return price > 15000 && price <= 50000;
      case PriceFilter.above50k:
        return price > 50000;
    }
  }
}

/// Pasangan destinasi + data wishlist pengguna.
class WishlistEntry {
  final Destination destination;
  final WishlistItem item;
  const WishlistEntry({required this.destination, required this.item});
}

/// State lintas halaman: daftar destinasi, pencarian, filter, urutan, wishlist.
/// Sumber utama Firestore, dengan cache lokal SQLite saat offline.
class DestinationProvider extends ChangeNotifier {
  final FirestoreService _remote;
  final LocalDbService _local;

  DestinationProvider({FirestoreService? remote, LocalDbService? local})
      : _remote = remote ?? FirestoreService(),
        _local = local ?? LocalDbService.instance;

  List<Destination> _items = [];
  Map<String, WishlistItem> _wishlist = {};
  bool _loading = false;
  bool _usingCache = false;
  String? _error;
  String _query = '';
  String _category = 'Semua';
  SortOption _sort = SortOption.nameAsc;
  PriceFilter _price = PriceFilter.all;

  // Lokasi pengguna (GPS) untuk fitur "terdekat"
  final LocationService _location = LocationService();
  double? _myLat;
  double? _myLon;
  bool _locating = false;
  String? _locationError;

  List<Destination> get items => _items;
  bool get loading => _loading;
  bool get usingCache => _usingCache;
  String? get error => _error;
  String get category => _category;
  SortOption get sort => _sort;
  PriceFilter get priceFilter => _price;
  bool get hasActiveFilter => _sort != SortOption.nameAsc || _price != PriceFilter.all;
  int get wishlistCount => _wishlist.length;

  bool get hasLocation => _myLat != null && _myLon != null;
  double? get myLat => _myLat;
  double? get myLon => _myLon;
  bool get locating => _locating;
  String? get locationError => _locationError;

  double? distanceKmTo(Destination d) {
    if (!hasLocation) return null;
    return distanceKm(_myLat!, _myLon!, d.latitude, d.longitude);
  }

  String? distanceLabel(Destination d) {
    final km = distanceKmTo(d);
    return km == null ? null : formatDistance(km);
  }

  /// Membaca lokasi GPS. Mengembalikan true bila berhasil.
  Future<bool> locateMe() async {
    _locating = true;
    _locationError = null;
    notifyListeners();
    try {
      final loc = await _location.getCurrent();
      _myLat = loc.latitude;
      _myLon = loc.longitude;
      return true;
    } catch (e) {
      _locationError = friendlyError(e);
      return false;
    } finally {
      _locating = false;
      notifyListeners();
    }
  }

  /// Ambil lokasi lalu urutkan dari yang terdekat.
  Future<void> selectNearest() async {
    final ok = await locateMe();
    if (ok) setSort(SortOption.nearest);
  }

  List<Destination> get filtered {
    final q = _query.trim().toLowerCase();
    final list = _items.where((d) {
      final okCat = _category == 'Semua' || d.category == _category;
      final okQuery = q.isEmpty ||
          d.name.toLowerCase().contains(q) ||
          d.address.toLowerCase().contains(q);
      return okCat && okQuery && _price.matches(d.ticketPrice);
    }).toList();

    switch (_sort) {
      case SortOption.nameAsc:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
      case SortOption.ratingDesc:
        list.sort((a, b) {
          final c = b.rating.compareTo(a.rating);
          if (c != 0) return c;
          final r = b.reviewCount.compareTo(a.reviewCount);
          return r != 0 ? r : a.name.compareTo(b.name);
        });
        break;
      case SortOption.priceAsc:
        list.sort((a, b) {
          final c = a.ticketPrice.compareTo(b.ticketPrice);
          return c != 0 ? c : a.name.compareTo(b.name);
        });
        break;
      case SortOption.nearest:
        if (hasLocation) {
          list.sort((a, b) => distanceKmTo(a)!.compareTo(distanceKmTo(b)!));
        } else {
          list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        }
        break;
    }
    return list;
  }

  List<WishlistEntry> get wishlistEntries {
    final list = <WishlistEntry>[];
    for (final d in _items) {
      final w = _wishlist[d.id];
      if (w != null) list.add(WishlistEntry(destination: d, item: w));
    }
    list.sort((a, b) => b.item.addedAt.compareTo(a.item.addedAt));
    return list;
  }

  bool isWishlisted(String id) => _wishlist.containsKey(id);
  WishlistItem? wishlistItemOf(String id) => _wishlist[id];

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

  void setSort(SortOption v) {
    _sort = v;
    notifyListeners();
  }

  void setPriceFilter(PriceFilter v) {
    _price = v;
    notifyListeners();
  }

  void resetFilters() {
    _sort = SortOption.nameAsc;
    _price = PriceFilter.all;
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

  /// Tambah ke wishlist bila belum ada, hapus bila sudah ada.
  Future<void> toggleWishlist(String uid, String destId) async {
    final old = _wishlist[destId];
    if (old == null) {
      final item = WishlistItem(
        destinationId: destId,
        addedAt: DateTime.now().millisecondsSinceEpoch,
      );
      _wishlist[destId] = item;
      notifyListeners();
      await PrefsService.saveWishlist(uid, _wishlist);
      try {
        await _remote.setWishlistItem(uid, item);
      } catch (e) {
        _wishlist.remove(destId);
        await PrefsService.saveWishlist(uid, _wishlist);
        notifyListeners();
        rethrow;
      }
    } else {
      _wishlist.remove(destId);
      notifyListeners();
      await PrefsService.saveWishlist(uid, _wishlist);
      try {
        await _remote.removeWishlistItem(uid, destId);
      } catch (e) {
        _wishlist[destId] = old;
        await PrefsService.saveWishlist(uid, _wishlist);
        notifyListeners();
        rethrow;
      }
    }
  }

  /// Ubah status dikunjungi / catatan / tanggal rencana.
  Future<void> updateWishlistItem(String uid, WishlistItem item) async {
    final old = _wishlist[item.destinationId];
    _wishlist[item.destinationId] = item;
    notifyListeners();
    await PrefsService.saveWishlist(uid, _wishlist);
    try {
      await _remote.setWishlistItem(uid, item);
    } catch (e) {
      if (old != null) {
        _wishlist[item.destinationId] = old;
      } else {
        _wishlist.remove(item.destinationId);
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
    _sort = SortOption.nameAsc;
    _price = PriceFilter.all;
    _myLat = null;
    _myLon = null;
    _locationError = null;
    notifyListeners();
  }

  Future<void> clearCache() => _local.clear();
}
