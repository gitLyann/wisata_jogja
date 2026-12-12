// Job 11: REST API & JSON.
// Menguji service HTTP tanpa internet memakai MockClient (package:http/testing),
// termasuk parsing JSON (jsonDecode + fromJson) dan penanganan error.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wisata_jogja/config/api_config.dart';
import 'package:wisata_jogja/models/geo_place.dart';
import 'package:wisata_jogja/services/geocoding_service.dart';
import 'package:wisata_jogja/services/weather_service.dart';

/// Contoh respons asli Open-Meteo (dipersingkat).
const _weatherJson = {
  'latitude': -7.8,
  'longitude': 110.36,
  'current': {
    'temperature_2m': 29.4,
    'relative_humidity_2m': 70,
    'apparent_temperature': 33.1,
    'weather_code': 2,
    'wind_speed_10m': 8.5,
  },
  'daily': {
    'time': ['2026-12-10', '2026-12-11', '2026-12-12'],
    'weather_code': [2, 61, 95],
    'temperature_2m_max': [31.0, 30.2, 29.8],
    'temperature_2m_min': [23.5, 23.1, 22.9],
    'precipitation_probability_max': [20, 75, null],
  },
};

/// Contoh respons asli Nominatim (dipersingkat).
const _geocodeJson = [
  {
    'name': 'Candi Prambanan',
    'display_name': 'Candi Prambanan, Jalan Raya Solo-Yogyakarta, Bokoharjo, Sleman, '
        'Daerah Istimewa Yogyakarta, Indonesia',
    'lat': '-7.7520206',
    'lon': '110.4914674',
  },
  {
    'name': '',
    'display_name': 'Tugu Yogyakarta, Jalan Jenderal Sudirman, Gowongan, Yogyakarta',
    'lat': '-7.7829',
    'lon': '110.3671',
  },
];

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  group('WeatherService (Open-Meteo)', () {
    test('GET via HTTPS dengan parameter yang benar lalu parse JSON', () async {
      late Uri called;
      final service = WeatherService(
        client: MockClient((req) async {
          called = req.url;
          expect(req.method, 'GET');
          return _json(_weatherJson);
        }),
      );

      final w = await service.fetch(-7.8, 110.36);

      expect(called.scheme, 'https');
      expect(called.host, ApiConfig.weatherHost);
      expect(called.path, ApiConfig.weatherPath);
      expect(called.queryParameters['latitude'], '-7.8');
      expect(called.queryParameters['forecast_days'], '3');

      expect(w.temperature, 29.4);
      expect(w.feelsLike, 33.1);
      expect(w.humidity, 70);
      expect(w.code, 2);
      expect(w.daily, hasLength(3));
      expect(w.daily[1].date, DateTime(2026, 12, 11));
      expect(w.daily[1].rainChance, 75);
      expect(w.daily[2].rainChance, isNull); // null di JSON tetap aman
    });

    test('status selain 200 -> WeatherException berisi kode', () async {
      final service = WeatherService(
        client: MockClient((_) async => http.Response('Server error', 500)),
      );
      expect(
        () => service.fetch(0, 0),
        throwsA(isA<WeatherException>()
            .having((e) => e.message, 'message', contains('500'))),
      );
    });

    test('body bukan JSON -> WeatherException format', () async {
      final service = WeatherService(
        client: MockClient((_) async => http.Response('<html>bukan json</html>', 200)),
      );
      expect(
        () => service.fetch(0, 0),
        throwsA(isA<WeatherException>()
            .having((e) => e.message, 'message', contains('Format'))),
      );
    });

    test('JSON tanpa "current" -> WeatherException format', () async {
      final service = WeatherService(client: MockClient((_) async => _json({'daily': {}})));
      expect(() => service.fetch(0, 0), throwsA(isA<WeatherException>()));
    });

    test('tidak ada internet -> pesan ramah', () async {
      final service = WeatherService(
        client: MockClient((_) async => throw const SocketException('offline')),
      );
      expect(
        () => service.fetch(0, 0),
        throwsA(isA<WeatherException>()
            .having((e) => e.message, 'message', 'Tidak ada koneksi internet.')),
      );
    });
  });

  group('GeocodingService (Nominatim)', () {
    test('mengirim User-Agent & query, lalu parse list JSON', () async {
      late http.Request sent;
      final service = GeocodingService(
        client: MockClient((req) async {
          sent = req;
          return _json(_geocodeJson);
        }),
      );

      final places = await service.search('Prambanan');

      expect(sent.headers['User-Agent'], ApiConfig.userAgent);
      expect(sent.url.host, ApiConfig.geocodeHost);
      expect(sent.url.queryParameters['q'], 'Prambanan');
      expect(sent.url.queryParameters['format'], 'jsonv2');

      expect(places, hasLength(2));
      expect(places.first.name, 'Candi Prambanan');
      expect(places.first.latitude, closeTo(-7.752, 0.001));
      expect(places.first.longitude, closeTo(110.491, 0.001));
      // "name" kosong -> diambil dari bagian pertama display_name
      expect(places[1].name, 'Tugu Yogyakarta');
    });

    test('hasil kosong -> list kosong', () async {
      final service = GeocodingService(client: MockClient((_) async => _json([])));
      expect(await service.search('xyz'), isEmpty);
    });

    test('status 429 (terlalu banyak permintaan) -> GeocodingException', () async {
      final service = GeocodingService(
        client: MockClient((_) async => http.Response('Too Many Requests', 429)),
      );
      expect(() => service.search('a'), throwsA(isA<GeocodingException>()));
    });
  });

  test('GeoPlace.shortAddress mengambil 4 bagian pertama alamat', () {
    final p = GeoPlace.fromJson(_geocodeJson.first);
    expect(p.shortAddress, 'Candi Prambanan, Jalan Raya Solo-Yogyakarta, Bokoharjo, Sleman');
  });
}
