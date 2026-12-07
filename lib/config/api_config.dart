/// Satu-satunya file konfigurasi REST API (Job: Integrasi API).
/// Open-Meteo (https://open-meteo.com) gratis & tidak memerlukan API key.
/// Jika kelak memakai API berkunci, isi [weatherApiKey] di sini (jangan di file lain).
class ApiConfig {
  ApiConfig._();

  static const String weatherHost = 'api.open-meteo.com'; // selalu HTTPS
  static const String weatherPath = '/v1/forecast';
  static const String weatherApiKey = ''; // kosong = tidak dipakai
  // Pencarian lokasi (geocoding) - OpenStreetMap Nominatim, gratis, tanpa API key.
  // Kebijakan: wajib User-Agent yang jelas, maksimal 1 permintaan/detik.
  static const String geocodeHost = 'nominatim.openstreetmap.org';
  static const String geocodePath = '/search';
  static const String userAgent = 'WisataJogja/1.0 (TIN6145 student project)';

  static const Duration timeout = Duration(seconds: 10);
}
