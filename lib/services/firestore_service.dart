import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/destination.dart';
import '../models/event_item.dart';
import '../models/itinerary.dart';
import '../models/review.dart';
import '../models/wishlist_item.dart';

/// Akses Cloud Firestore: destinasi, ulasan, wishlist.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const Duration _timeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> get _dest => _db.collection('destinations');

  String newId() => _dest.doc().id;

  // ---------- Destinasi (CRUD) ----------
  Future<List<Destination>> fetchDestinations() async {
    final snap = await _dest.orderBy('name').get().timeout(_timeout);
    return snap.docs
        .map((d) => Destination.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  Future<Destination?> fetchDestination(String id) async {
    final doc = await _dest.doc(id).get().timeout(_timeout);
    if (!doc.exists) return null;
    return Destination.fromJson({...doc.data()!, 'id': doc.id});
  }

  Future<void> saveDestination(Destination d) async {
    await _dest.doc(d.id).set(d.toMap()).timeout(_timeout);
  }

  Future<void> deleteDestination(String id) async {
    final reviews = await _dest.doc(id).collection('reviews').get().timeout(_timeout);
    final batch = _db.batch();
    for (final r in reviews.docs) {
      batch.delete(r.reference);
    }
    batch.delete(_dest.doc(id));
    await batch.commit().timeout(_timeout);
  }

  Future<void> seed(List<Destination> items) async {
    final batch = _db.batch();
    for (final d in items) {
      batch.set(_dest.doc(d.id), d.toMap());
    }
    await batch.commit().timeout(_timeout);
  }

  // ---------- Ulasan ----------
  Stream<List<Review>> reviewsStream(String destId) {
    return _dest
        .doc(destId)
        .collection('reviews')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Review.fromJson(d.data(), id: d.id)).toList());
  }

  Future<void> addReview(String destId, Review r) async {
    await _dest.doc(destId).collection('reviews').add(r.toMap()).timeout(_timeout);
    await _recalculateRating(destId);
  }

  Future<void> deleteReview(String destId, String reviewId) async {
    await _dest.doc(destId).collection('reviews').doc(reviewId).delete().timeout(_timeout);
    await _recalculateRating(destId);
  }

  Future<void> _recalculateRating(String destId) async {
    final snap = await _dest.doc(destId).collection('reviews').get().timeout(_timeout);
    final ratings =
        snap.docs.map((d) => (d.data()['rating'] as num?)?.toDouble() ?? 0.0).toList();
    final avg = ratings.isEmpty ? 0.0 : ratings.reduce((a, b) => a + b) / ratings.length;
    await _dest.doc(destId).update({
      'rating': double.parse(avg.toStringAsFixed(1)),
      'reviewCount': ratings.length,
    }).timeout(_timeout);
  }

  // ---------- Wishlist (map `wishlistItems` di dokumen users/{uid}) ----------
  Future<Map<String, WishlistItem>> fetchWishlist(String uid) async {
    final doc = await _db.collection('users').doc(uid).get().timeout(_timeout);
    final data = doc.data() ?? <String, dynamic>{};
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
    // Kompatibilitas data lama (array id saja)
    final legacy = data['wishlist'];
    if (legacy is List) {
      for (final e in legacy) {
        final id = e.toString();
        result.putIfAbsent(id, () => WishlistItem(destinationId: id));
      }
    }
    return result;
  }

  Future<void> setWishlistItem(String uid, WishlistItem item) async {
    await _db.collection('users').doc(uid).set({
      'wishlistItems': {item.destinationId: item.toMap()},
    }, SetOptions(merge: true)).timeout(_timeout);
  }

  Future<void> removeWishlistItem(String uid, String destId) async {
    await _db.collection('users').doc(uid).set({
      'wishlistItems': {destId: FieldValue.delete()},
      'wishlist': FieldValue.arrayRemove([destId]),
    }, SetOptions(merge: true)).timeout(_timeout);
  }

  // ---------- Event / Budaya (koleksi `events`) ----------
  CollectionReference<Map<String, dynamic>> get _events => _db.collection('events');

  String newEventId() => _events.doc().id;

  Future<List<EventItem>> fetchEvents() async {
    final snap = await _events.orderBy('startAt').get().timeout(_timeout);
    return snap.docs.map((d) => EventItem.fromJson(d.data(), id: d.id)).toList();
  }

  Future<void> saveEvent(EventItem e) async {
    await _events.doc(e.id).set(e.toMap()).timeout(_timeout);
  }

  Future<void> deleteEvent(String id) async {
    await _events.doc(id).delete().timeout(_timeout);
  }

  Future<void> seedEvents(List<EventItem> items) async {
    final batch = _db.batch();
    for (final e in items) {
      batch.set(_events.doc(e.id), e.toMap());
    }
    await batch.commit().timeout(_timeout);
  }

  // ---------- Rencana perjalanan (users/{uid}/itineraries) ----------
  CollectionReference<Map<String, dynamic>> _itineraries(String uid) =>
      _db.collection('users').doc(uid).collection('itineraries');

  String newItineraryId(String uid) => _itineraries(uid).doc().id;

  Future<List<Itinerary>> fetchItineraries(String uid) async {
    final snap =
        await _itineraries(uid).orderBy('createdAt', descending: true).get().timeout(_timeout);
    return snap.docs.map((d) => Itinerary.fromJson(d.data(), id: d.id)).toList();
  }

  Future<void> saveItinerary(String uid, Itinerary it) async {
    await _itineraries(uid).doc(it.id).set(it.toMap()).timeout(_timeout);
  }

  Future<void> deleteItinerary(String uid, String id) async {
    await _itineraries(uid).doc(id).delete().timeout(_timeout);
  }
}
