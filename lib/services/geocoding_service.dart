import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/geo_place.dart';

class GeocodingException implements Exception {
  final String message;
  GeocodingException(this.message);
  @override
  String toString() => message;
}

/// REST API pencarian lokasi: nama tempat -> latitude & longitude.
class GeocodingService {
  final http.Client _client;
  GeocodingService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<GeoPlace>> search(String query) async {
    final uri = Uri.https(ApiConfig.geocodeHost, ApiConfig.geocodePath, {
      'q': query,
      'format': 'jsonv2',
      'limit': '8',
      'countrycodes': 'id',
      'accept-language': 'id',
      // Memprioritaskan area DIY (kiri, atas, kanan, bawah); tidak membatasi hasil.
      'viewbox': '109.8,-7.5,110.9,-8.3',
    });
    try {
      final res = await _client
          .get(uri, headers: {'User-Agent': ApiConfig.userAgent})
          .timeout(ApiConfig.timeout);
      if (res.statusCode != 200) {
        throw GeocodingException('Layanan pencarian error (kode ${res.statusCode})');
      }
      final list = jsonDecode(res.body) as List;
      return list.map((e) => GeoPlace.fromJson(e as Map<String, dynamic>)).toList();
    } on TimeoutException {
      throw GeocodingException('Waktu pencarian habis. Coba lagi.');
    } on SocketException {
      throw GeocodingException('Tidak ada koneksi internet.');
    } on FormatException {
      throw GeocodingException('Format hasil pencarian tidak valid.');
    }
  }
}
