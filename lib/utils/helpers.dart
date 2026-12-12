import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/weather.dart';

/// Fungsi bantu (Job 2: Dasar Dart - null safety, List, Map, fungsi terpisah).

const List<String> kCategories = ['Budaya', 'Alam', 'Pantai', 'Kuliner', 'Belanja'];

const Map<String, IconData> kCategoryIcons = {
  'Budaya': Icons.temple_buddhist,
  'Alam': Icons.forest,
  'Pantai': Icons.beach_access,
  'Kuliner': Icons.restaurant,
  'Belanja': Icons.shopping_bag,
};

const Map<String, Color> kCategoryColors = {
  'Budaya': Color(0xFF8D6E63),
  'Alam': Color(0xFF2E7D32),
  'Pantai': Color(0xFF0288D1),
  'Kuliner': Color(0xFFEF6C00),
  'Belanja': Color(0xFF7B1FA2),
};

IconData categoryIcon(String c) => kCategoryIcons[c] ?? Icons.place;
Color categoryColor(String c) => kCategoryColors[c] ?? const Color(0xFF00796B);

String formatRupiah(int value) {
  if (value <= 0) return 'Gratis';
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp $buf';
}

String formatDate(int millis) {
  if (millis <= 0) return '-';
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

String shortDay(DateTime d) {
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  return days[d.weekday - 1];
}

String weatherLabel(int code) {
  switch (code) {
    case 0:
      return 'Cerah';
    case 1:
      return 'Cerah berawan';
    case 2:
      return 'Berawan sebagian';
    case 3:
      return 'Mendung';
    case 45:
    case 48:
      return 'Berkabut';
    case 51:
    case 53:
    case 55:
    case 56:
    case 57:
      return 'Gerimis';
    case 61:
      return 'Hujan ringan';
    case 63:
      return 'Hujan sedang';
    case 65:
      return 'Hujan lebat';
    case 66:
    case 67:
      return 'Hujan dingin';
    case 80:
      return 'Hujan ringan lokal';
    case 81:
      return 'Hujan lokal';
    case 82:
      return 'Hujan deras lokal';
    case 95:
    case 96:
    case 99:
      return 'Badai petir';
    default:
      return 'Berawan';
  }
}

/// Label hari untuk prakiraan: index 0 = Hari ini, 1 = Besok, selebihnya nama hari.
String forecastDayLabel(int index, DateTime date) {
  if (index == 0) return 'Hari ini';
  if (index == 1) return 'Besok';
  return shortDay(date);
}

IconData weatherIcon(int code) {
  if (code == 0) return Icons.wb_sunny;
  if (code <= 3) return Icons.cloud;
  if (code == 45 || code == 48) return Icons.foggy;
  if (code >= 51 && code <= 67) return Icons.grain;
  if (code >= 80 && code <= 82) return Icons.beach_access;
  if (code >= 95) return Icons.thunderstorm;
  return Icons.cloud;
}

String? validateRequired(String? v, String label) {
  if (v == null || v.trim().isEmpty) return '$label wajib diisi';
  return null;
}

String? validateEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'Email wajib diisi';
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());
  return ok ? null : 'Format email tidak valid';
}

/// Kata sandi BARU (registrasi / ubah sandi): minimal 8 karakter.
String? validatePassword(String? v) {
  if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
  if (v.length < 8) return 'Kata sandi minimal 8 karakter';
  return null;
}

/// Login: cukup tidak boleh kosong (akun lama bisa saja bersandi < 8 karakter).
String? validateLoginPassword(String? v) {
  if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
  return null;
}

/// Nomor telepon: hanya angka (boleh diawali +, spasi/strip diabaikan), 10-15 digit.
/// [required] = false berarti boleh dikosongkan (mis. di Ubah Profil).
String? validatePhone(String? v, {bool required = true}) {
  if (v == null || v.trim().isEmpty) return required ? 'Nomor telepon tidak boleh kosong' : null;
  final cleaned = v.trim().replaceAll(RegExp(r'[\s-]'), '');
  if (!RegExp(r'^\+?[0-9]+$').hasMatch(cleaned)) {
    return 'Nomor telepon hanya boleh berisi angka';
  }
  final digits = cleaned.replaceAll('+', '');
  if (digits.length < 10) return 'Nomor telepon minimal 10 digit';
  if (digits.length > 15) return 'Nomor telepon maksimal 15 digit';
  return null;
}

/// Konfirmasi kata sandi harus sama dengan [original].
String? validateConfirmPassword(String? v, String original) {
  if (v == null || v.isEmpty) return 'Ulangi kata sandi';
  if (v != original) return 'Kata sandi tidak sama';
  return null;
}

/// Nama: wajib, 3-50 karakter, tidak boleh mengandung angka.
String? validateName(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Nama wajib diisi';
  if (s.length < 3) return 'Nama minimal 3 karakter';
  if (s.length > 50) return 'Nama maksimal 50 karakter';
  if (RegExp(r'\d').hasMatch(s)) return 'Nama tidak boleh mengandung angka';
  return null;
}

/// Teks wajib dengan panjang minimal [min] karakter.
String? validateMinLength(String? v, String label, int min) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return '$label wajib diisi';
  if (s.length < min) return '$label minimal $min karakter (sekarang ${s.length})';
  return null;
}

/// Harga tiket: angka bulat 0 (gratis) s/d [max].
String? validateTicketPrice(String? v, {int max = 10000000}) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'Harga wajib diisi (0 = gratis)';
  final n = int.tryParse(s);
  if (n == null) return 'Masukkan angka bulat tanpa titik';
  if (n < 0) return 'Harga tidak boleh negatif';
  if (n > max) return 'Harga maksimal ${formatRupiah(max)}';
  return null;
}

/// URL gambar opsional; bila diisi harus alamat HTTPS yang valid.
String? validateImageUrl(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return null;
  final uri = Uri.tryParse(s);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return 'Gunakan alamat HTTPS yang valid (https://...)';
  }
  return null;
}

double? parseDouble(String? v) => double.tryParse((v ?? '').trim().replaceAll(',', '.'));

String friendlyError(Object e) {
  if (e is TimeoutException) {
    return 'Koneksi lambat atau tidak tersedia. Coba lagi.';
  }
  final s = e.toString();
  return s.startsWith('Exception: ') ? s.substring(11) : s;
}

/// Saran singkat untuk pengunjung berdasarkan cuaca hari ini.
String weatherAdvice(WeatherData w) {
  final rain = w.daily.isNotEmpty ? (w.daily.first.rainChance ?? 0) : 0;
  final code = w.code;
  final isRainy = code >= 51 && code <= 82;

  if (code >= 95) {
    return 'Ada potensi badai petir. Sebaiknya tunda kunjungan ke area terbuka.';
  }
  if (isRainy || rain >= 60) {
    final pct = rain > 0 ? ' ($rain%)' : '';
    return 'Peluang hujan tinggi$pct. Bawa payung atau jas hujan dan pakai alas kaki anti licin.';
  }
  if (code == 45 || code == 48) {
    return 'Berkabut, jarak pandang terbatas. Hati-hati di perjalanan.';
  }
  if (w.temperature >= 32) {
    return 'Cuaca panas (${w.temperature.round()}°C). Bawa topi, air minum, dan tabir surya.';
  }
  if (rain >= 30) {
    return 'Ada kemungkinan hujan ($rain%). Siapkan payung lipat untuk berjaga-jaga.';
  }
  if (code <= 1) {
    return 'Cuaca cerah, cocok untuk berfoto dan menikmati pemandangan.';
  }
  return 'Cuaca cukup nyaman untuk berkunjung.';
}

/// Jarak dua titik koordinat (km) dengan rumus Haversine.
double distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const earthRadiusKm = 6371.0;
  double rad(double deg) => deg * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * earthRadiusKm * math.asin(math.sqrt(a));
}

String formatDistance(double km) {
  if (km < 1) return '${(km * 1000).round()} m';
  if (km < 100) return '${km.toStringAsFixed(1)} km';
  return '${km.round()} km';
}

const List<String> kMonthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

String formatDateLong(int millis) {
  if (millis <= 0) return '-';
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  return '${d.day} ${kMonthShort[d.month - 1]} ${d.year}';
}

String formatDateRange(int startAt, int endAt) {
  if (endAt <= 0) return formatDateLong(startAt);
  final s = DateTime.fromMillisecondsSinceEpoch(startAt);
  final e = DateTime.fromMillisecondsSinceEpoch(endAt);
  if (s.year == e.year && s.month == e.month && s.day == e.day) {
    return formatDateLong(startAt);
  }
  return '${formatDateLong(startAt)} - ${formatDateLong(endAt)}';
}

/// Saran singkat untuk satu hari di rencana perjalanan, dari prakiraan harian.
String dayWeatherAdvice(DailyForecast f) {
  final rain = f.rainChance ?? 0;
  if (f.code >= 95) {
    return 'Potensi badai petir: utamakan destinasi dalam ruangan (museum, kuliner, belanja).';
  }
  if (rain >= 60 || (f.code >= 61 && f.code <= 82)) {
    return 'Kemungkinan hujan tinggi: bawa payung/jas hujan, kunjungi tempat terbuka di pagi hari.';
  }
  if (rain >= 30) return 'Ada peluang hujan: siapkan payung lipat.';
  if (f.tempMax >= 32) return 'Cuaca panas: bawa air minum, topi, dan tabir surya.';
  return 'Cuaca mendukung untuk berwisata.';
}
