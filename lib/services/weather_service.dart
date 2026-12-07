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

    try {
      final res = await _client.get(uri).timeout(ApiConfig.timeout);
      if (res.statusCode != 200) {
        throw WeatherException('Server cuaca error (kode ${res.statusCode})');
      }
      return WeatherData.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } on TimeoutException {
      throw WeatherException('Waktu permintaan cuaca habis. Coba lagi.');
    } on SocketException {
      throw WeatherException('Tidak ada koneksi internet.');
    } on FormatException {
      throw WeatherException('Format data cuaca tidak valid.');
    }
  }
}
