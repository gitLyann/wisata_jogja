import 'package:share_plus/share_plus.dart';
import '../models/destination.dart';
import '../models/itinerary.dart';
import 'helpers.dart';

/// Tautan Google Maps ke koordinat destinasi.
String mapsLink(Destination d) => Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${d.latitude},${d.longitude}',
    }).toString();

/// Teks untuk membagikan satu destinasi (WhatsApp, Telegram, dll).
String destinationShareText(Destination d) {
  final b = StringBuffer()
    ..writeln('📍 ${d.name} (${d.category})')
    ..writeln(d.reviewCount == 0
        ? '⭐ Belum ada ulasan'
        : '⭐ ${d.rating.toStringAsFixed(1)} dari ${d.reviewCount} ulasan')
    ..writeln('🎟️ Tiket: ${formatRupiah(d.ticketPrice)}');
  if (d.address.isNotEmpty) b.writeln('🏠 ${d.address}');
  final desc = d.description.trim();
  if (desc.isNotEmpty) {
    b
      ..writeln()
      ..writeln(desc.length > 160 ? '${desc.substring(0, 157).trimRight()}...' : desc);
  }
  b
    ..writeln()
    ..writeln('Lokasi: ${mapsLink(d)}')
    ..write('Dibagikan dari aplikasi WisataJogja');
  return b.toString();
}

/// Teks untuk membagikan rencana perjalanan per hari + perkiraan biaya tiket.
/// [lookup] mencari destinasi dari id (null bila sudah dihapus).
String itineraryShareText(Itinerary it, Destination? Function(String id) lookup) {
  final b = StringBuffer()..writeln('🗺️ ${it.title} (${it.days} hari)');
  if (it.startDate > 0) {
    final end = DateTime.fromMillisecondsSinceEpoch(it.startDate)
        .add(Duration(days: it.days - 1));
    b.writeln('📅 ${formatDateRange(it.startDate, end.millisecondsSinceEpoch)}');
  }
  var total = 0;
  for (var day = 1; day <= it.days; day++) {
    final items = it.itemsOfDay(day).map(lookup).whereType<Destination>().toList();
    b
      ..writeln()
      ..writeln('Hari $day:');
    if (items.isEmpty) {
      b.writeln('  (belum ada destinasi)');
      continue;
    }
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      total += d.ticketPrice;
      b.writeln('  ${i + 1}. ${d.name} - ${formatRupiah(d.ticketPrice)}');
    }
  }
  b
    ..writeln()
    ..writeln('💰 Perkiraan tiket: ${formatRupiah(total)} per orang')
    ..write('Dibuat dengan aplikasi WisataJogja');
  return b.toString();
}

/// Membuka lembar bagikan bawaan Android.
Future<void> shareText(String text, {String? subject}) async {
  await SharePlus.instance.share(ShareParams(text: text, subject: subject));
}
