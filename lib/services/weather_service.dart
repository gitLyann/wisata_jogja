import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/weather.dart';

class WeatherException implements Exception {
  final String message;
  WeatherException(this.message);
  @override
  String toString() => message;
}

/// REST API cuaca (Open-Meteo) lewat package http, HTTPS, timeout, try-catch.
class WeatherService {
  final http.Client _client;
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  Future<WeatherData> fetch(double lat, double lon) async {
    final params = <String, String>{
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'forecast_days': '3',
      'timezone': 'auto',
    };
    if (ApiConfig.weatherApiKey.isNotEmpty) {
      params['apikey'] = ApiConfig.weatherApiKey;
    }
    final uri = Uri.https(ApiConfig.weatherHost, ApiConfig.weatherPath, params);

    final json = await _getJson(uri);
    return _parse(() => WeatherData.fromJson(json));
  }

  /// Batas prakiraan Open-Meteo: hari ini s/d 15 hari ke depan (16 hari).
  static const int maxForecastDays = 16;

  /// true bila [date] masih dalam jangkauan prakiraan (hari ini s/d H+15).
  static bool inForecastRange(DateTime date, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = day.difference(today).inDays;
    return diff >= 0 && diff < maxForecastDays;
  }

  /// Prakiraan harian untuk tanggal tertentu (dipakai di Rencana Perjalanan).
  /// Memakai parameter `start_date` & `end_date` (format yyyy-MM-dd).
  Future<List<DailyForecast>> fetchDaily(
    double lat,
    double lon, {
    required DateTime start,
    DateTime? end,
  }) async {
    final params = <String, String>{
      'latitude': lat.toString(),
      'longitude': lon.toString(),
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'timezone': 'auto',
      'start_date': _ymd(start),
      'end_date': _ymd(end ?? start),
    };
    if (ApiConfig.weatherApiKey.isNotEmpty) {
      params['apikey'] = ApiConfig.weatherApiKey;
    }
    final uri = Uri.https(ApiConfig.weatherHost, ApiConfig.weatherPath, params);
    final json = await _getJson(uri);
    return _parse(() => DailyForecast.listFromJson(json['daily'] as Map<String, dynamic>?));
  }

  /// JSON yang strukturnya tidak sesuai model -> pesan error yang ramah.
  T _parse<T>(T Function() parser) {
    try {
      return parser();
    } on FormatException {
      throw WeatherException('Format data cuaca tidak valid.');
    } on TypeError {
      throw WeatherException('Format data cuaca tidak valid.');
    }
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// GET + cek status + decode JSON, dengan pesan error yang ramah.
  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    try {
      final res = await _client.get(uri).timeout(ApiConfig.timeout);
      if (res.statusCode != 200) {
        throw WeatherException('Server cuaca error (kode ${res.statusCode})');
      }
      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Respons bukan objek JSON');
      }
      return body;
    } on TimeoutException {
      throw WeatherException('Waktu permintaan cuaca habis. Coba lagi.');
    } on SocketException {
      throw WeatherException('Tidak ada koneksi internet.');
    } on FormatException {
      throw WeatherException('Format data cuaca tidak valid.');
    }
  }
}
