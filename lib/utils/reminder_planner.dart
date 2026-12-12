import '../models/destination.dart';
import '../models/itinerary.dart';
import '../providers/destination_provider.dart' show WishlistEntry;

/// Satu notifikasi terjadwal. [group] dipakai untuk membatalkan/menjadwalkan
/// ulang satu kelompok sekaligus (wishlist atau rencana perjalanan).
class PlannedReminder {
  final int id;
  final String group;
  final String key;
  final String title;
  final String body;
  final DateTime at;

  PlannedReminder({
    required this.group,
    required this.key,
    required this.title,
    required this.body,
    required this.at,
  }) : id = stableId('$group:$key');

  String get payload => '$group:$key';
}

/// Grup notifikasi.
const String kWishlistGroup = 'wish';
const String kTripGroup = 'trip';

/// Jam pengingat: malam sebelumnya & pagi hari-H.
const int kEveningHour = 19;
const int kMorningHour = 7;

/// Id notifikasi yang selalu sama untuk teks yang sama (hash FNV-1a 31 bit),
/// sehingga jadwal bisa diperbarui tanpa duplikat.
int stableId(String key) {
  var h = 0x811c9dc5;
  for (final c in key.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h & 0x7fffffff;
}

DateTime _at(DateTime day, int hour) => DateTime(day.year, day.month, day.day, hour);

/// Pengingat dari daftar "Ingin dikunjungi" yang punya tanggal rencana dan
/// belum dikunjungi: H-1 pukul 19.00 dan hari-H pukul 07.00.
/// Jadwal yang sudah lewat dari [now] tidak dibuat.
List<PlannedReminder> wishlistReminders(List<WishlistEntry> entries, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final result = <PlannedReminder>[];
  for (final e in entries) {
    if (e.item.visited || e.item.plannedAt <= 0) continue;
    final day = DateTime.fromMillisecondsSinceEpoch(e.item.plannedAt);
    final name = e.destination.name;
    final note = e.item.note.trim();
    result.addAll([
      PlannedReminder(
        group: kWishlistGroup,
        key: '${e.destination.id}:eve',
        title: 'Besok ke $name',
        body: note.isNotEmpty ? 'Catatanmu: $note' : 'Cek cuaca & rute di WisataJogja.',
        at: _at(day.subtract(const Duration(days: 1)), kEveningHour),
      ),
      PlannedReminder(
        group: kWishlistGroup,
        key: '${e.destination.id}:day',
        title: 'Hari ini: kunjungi $name',
        body: 'Selamat berwisata! Jangan lupa tandai "Sudah dikunjungi".',
        at: _at(day, kMorningHour),
      ),
    ]);
  }
  return result.where((r) => r.at.isAfter(n)).toList();
}

/// Pengingat rencana perjalanan: H-1 pukul 19.00, lalu tiap hari perjalanan
/// pukul 07.00 berisi daftar destinasi hari itu.
List<PlannedReminder> itineraryReminders(
  List<Itinerary> items,
  Destination? Function(String id) lookup, {
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  final result = <PlannedReminder>[];
  for (final it in items) {
    if (it.startDate <= 0 || it.totalItems == 0) continue;
    final start = DateTime.fromMillisecondsSinceEpoch(it.startDate);
    result.add(PlannedReminder(
      group: kTripGroup,
      key: '${it.id}:eve',
      title: 'Besok mulai: ${it.title}',
      body: '${it.totalItems} destinasi dalam ${it.days} hari. Cek prakiraan cuaca dulu, ya.',
      at: _at(start.subtract(const Duration(days: 1)), kEveningHour),
    ));
    for (var day = 1; day <= it.days; day++) {
      final names = it.itemsOfDay(day).map(lookup).whereType<Destination>().map((d) => d.name);
      if (names.isEmpty) continue;
      result.add(PlannedReminder(
        group: kTripGroup,
        key: '${it.id}:d$day',
        title: '${it.title} - Hari $day',
        body: 'Tujuan hari ini: ${names.join(', ')}',
        at: _at(DateTime(start.year, start.month, start.day + day - 1), kMorningHour),
      ));
    }
  }
  return result.where((r) => r.at.isAfter(n)).toList();
}
