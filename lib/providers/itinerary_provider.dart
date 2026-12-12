import 'package:flutter/foundation.dart';
import '../models/itinerary.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';

class ItineraryProvider extends ChangeNotifier {
  final FirestoreService _remote;
  ItineraryProvider({FirestoreService? remote}) : _remote = remote ?? FirestoreService();

  List<Itinerary> _items = [];
  bool _loading = false;
  String? _error;
  String? _loadedUid;

  List<Itinerary> get items => _items;
  bool get loading => _loading;
  String? get error => _error;

  /// true bila rencana milik [uid] sudah berhasil dimuat dari Firestore.
  bool isLoadedFor(String uid) => _loadedUid == uid;

  String newId(String uid) => _remote.newItineraryId(uid);

  Future<void> load(String uid) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _remote.fetchItineraries(uid);
      _loadedUid = uid;
    } catch (e) {
      _error = 'Gagal memuat rencana: ${friendlyError(e)}';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> save(String uid, Itinerary it) async {
    await _remote.saveItinerary(uid, it);
    final idx = _items.indexWhere((x) => x.id == it.id);
    if (idx >= 0) {
      _items[idx] = it;
    } else {
      _items.insert(0, it);
    }
    notifyListeners();
  }

  Future<void> delete(String uid, String id) async {
    await _remote.deleteItinerary(uid, id);
    _items.removeWhere((x) => x.id == id);
    notifyListeners();
  }

  void clear() {
    _items = [];
    _error = null;
    _loadedUid = null;
    notifyListeners();
  }
}
