import 'dart:async';
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  final String message;
  LocationException(this.message);
  @override
  String toString() => message;
}

class UserLocation {
  final double latitude;
  final double longitude;
  const UserLocation(this.latitude, this.longitude);
}

/// Membaca lokasi pengguna lewat GPS (package geolocator).
class LocationService {
  Future<UserLocation> getCurrent() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw LocationException('GPS belum aktif. Nyalakan GPS lalu coba lagi.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException('Izin lokasi ditolak.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
          'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan > Aplikasi > Izin.');
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return UserLocation(pos.latitude, pos.longitude);
    } on TimeoutException {
      throw LocationException(
          'Gagal mendapatkan lokasi (waktu habis). Pastikan GPS aktif lalu coba lagi.');
    }
  }
}
