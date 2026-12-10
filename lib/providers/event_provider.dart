import 'package:flutter/foundation.dart';
import '../data/seed_data.dart';
import '../models/event_item.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';

class EventProvider extends ChangeNotifier {
  final FirestoreService _remote;
  EventProvider({FirestoreService? remote}) : _remote = remote ?? FirestoreService();

  List<EventItem> _items = [];
  bool _loading = false;
  String? _error;
  bool _showPast = false;

  List<EventItem> get items => _items;
  bool get loading => _loading;
  String? get error => _error;
  bool get showPast => _showPast;

  static int _startOfToday() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).millisecondsSinceEpoch;
  }

  bool isPast(EventItem e) => e.lastDay < _startOfToday();

  List<EventItem> get visible {
    if (_showPast) return _items;
    return _items.where((e) => !isPast(e)).toList();
  }

  void setShowPast(bool v) {
    _showPast = v;
    notifyListeners();
  }

  String newId() => _remote.newEventId();

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _remote.fetchEvents();
    } catch (e) {
      _error = 'Gagal memuat event: ${friendlyError(e)}';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> save(EventItem e) async {
    await _remote.saveEvent(e);
    final idx = _items.indexWhere((x) => x.id == e.id);
    if (idx >= 0) {
      _items[idx] = e;
    } else {
      _items.add(e);
    }
    _items.sort((a, b) => a.startAt.compareTo(b.startAt));
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await _remote.deleteEvent(id);
    _items.removeWhere((x) => x.id == id);
    notifyListeners();
  }

  Future<void> seed(String uid) async {
    await _remote.seedEvents(SeedEvents.build(uid));
    await load();
  }
}
