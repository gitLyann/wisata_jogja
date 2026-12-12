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

/// REST API cuaca (Open-Meteo) lewat package http: GET, cek status code,
/// timeout, HTTPS, dan parsing JSON -> model lewat factory fromJson.
class WeatherService {
  final http.Client _client;
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  static const int _chunkSize = 40; // jumlah lokasi per permintaan

  Uri _buildUri(String latitudes, String longitudes) {
    final params = <String, String>{
      'latitude': latitudes,
      'longitude': longitudes,
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max',
      'forecast_days': '3',
      'timezone': 'auto',
    };
    if (ApiConfig.weatherApiKey.isNotEmpty) {
      params['apikey'] = ApiConfig.weatherApiKey;
    }
    return Uri.https(ApiConfig.weatherHost, ApiConfig.weatherPath, params);
  }

  /// Mengirim GET dan mengembalikan hasil jsonDecode. Menangani 200 / 404 / 5xx.
  Future<dynamic> _getJson(Uri uri) async {
    try {
      final res = await _client.get(uri).timeout(ApiConfig.timeout);
      if (res.statusCode == 404) {
        throw WeatherException('Data cuaca tidak ditemukan (404).');
      }
      if (res.statusCode >= 500) {
        throw WeatherException('Server cuaca sedang bermasalah (${res.statusCode}).');
      }
      if (res.statusCode != 200) {
        throw WeatherException('Server cuaca error (kode ${res.statusCode}).');
      }
      return jsonDecode(res.body);
    } on TimeoutException {
      throw WeatherException('Waktu permintaan cuaca habis. Coba lagi.');
    } on SocketException {
      throw WeatherException('Tidak ada koneksi internet.');
    } on FormatException {
      throw WeatherException('Format data cuaca tidak valid.');
    }
  }

  WeatherData _parse(Object? json) {
    try {
      return WeatherData.fromJson(json as Map<String, dynamic>);
    } on FormatException {
      throw WeatherException('Format data cuaca tidak valid.');
    } on TypeError {
      throw WeatherException('Format data cuaca tidak valid.');
    }
  }

  /// Cuaca untuk satu lokasi.
  Future<WeatherData> fetch(double lat, double lon) async {
    final json = await _getJson(_buildUri(lat.toString(), lon.toString()));
    if (json is List) {
      if (json.isEmpty) throw WeatherException('Data cuaca kosong.');
      return _parse(json.first);
    }
    return _parse(json);
  }

  /// Cuaca untuk banyak lokasi sekaligus (satu permintaan -> JSON array).
  /// Urutan hasil sama dengan urutan koordinat yang dikirim.
  Future<List<WeatherData>> fetchMany(List<double> lats, List<double> lons) async {
    if (lats.isEmpty || lats.length != lons.length) return [];
    final result = <WeatherData>[];
    for (var i = 0; i < lats.length; i += _chunkSize) {
      final end = i + _chunkSize > lats.length ? lats.length : i + _chunkSize;
      final json = await _getJson(_buildUri(
        lats.sublist(i, end).join(','),
        lons.sublist(i, end).join(','),
      ));
      if (json is List) {
        result.addAll(json.map(_parse));
      } else {
        result.add(_parse(json));
      }
    }
    return result;
  }
}
