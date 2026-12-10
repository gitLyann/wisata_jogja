import 'dart:async';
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

String? validatePassword(String? v) {
  if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
  if (v.length < 6) return 'Minimal 6 karakter';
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
