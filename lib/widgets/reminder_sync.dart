import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../providers/itinerary_provider.dart';
import '../providers/settings_provider.dart';
import '../services/reminder_service.dart';
import '../utils/reminder_planner.dart';

/// Menjaga jadwal notifikasi selalu sesuai data terbaru.
/// Setiap kali wishlist / rencana perjalanan berubah (atau pengingat
/// diaktifkan), jadwal grup terkait dibatalkan lalu dibuat ulang.
/// Tidak menampilkan apa pun selain [child].
class ReminderSync extends StatefulWidget {
  final Widget child;
  const ReminderSync({super.key, required this.child});

  @override
  State<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends State<ReminderSync> {
  String? _wishSig;
  String? _tripSig;
  String? _requestedTripsFor;

  static String _signature(List<PlannedReminder> list) => list
      .map((r) => '${r.id}@${r.at.millisecondsSinceEpoch}|${r.title}|${r.body}')
      .join(';');

  void _sync(String group, List<PlannedReminder> list) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await ReminderService.instance.syncGroup(group, list);
      } catch (e) {
        debugPrint('Gagal menjadwalkan pengingat ($group): $e');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final on = context.watch<SettingsProvider>().remindersOn;
    final uid = context.watch<AuthProvider>().user?.uid;
    final dest = context.watch<DestinationProvider>();
    final itin = context.watch<ItineraryProvider>();

    if (!on || uid == null) {
      _wishSig = null;
      _tripSig = null;
      return widget.child;
    }

    // Rencana perjalanan biasanya baru dimuat saat menu dibuka; muat sekali di sini.
    if (!itin.isLoadedFor(uid) && !itin.loading && _requestedTripsFor != uid) {
      _requestedTripsFor = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) => itin.load(uid));
    }

    // Nama destinasi diperlukan untuk isi notifikasi.
    if (dest.items.isNotEmpty) {
      final wish = wishlistReminders(dest.wishlistEntries);
      final wishSig = _signature(wish);
      if (wishSig != _wishSig) {
        _wishSig = wishSig;
        _sync(kWishlistGroup, wish);
      }
      if (itin.isLoadedFor(uid)) {
        final trips = itineraryReminders(itin.items, dest.byId);
        final tripSig = _signature(trips);
        if (tripSig != _tripSig) {
          _tripSig = tripSig;
          _sync(kTripGroup, trips);
        }
      }
    }
    return widget.child;
  }
}
