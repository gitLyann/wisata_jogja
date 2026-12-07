/// Hasil pencarian lokasi (geocoding) dari OpenStreetMap Nominatim.
class GeoPlace {
  final String name;
  final String displayName;
  final double latitude;
  final double longitude;

  const GeoPlace({
    required this.name,
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  factory GeoPlace.fromJson(Map<String, dynamic> json) {
    final display = json['display_name']?.toString() ?? '';
    final rawName = json['name']?.toString() ?? '';
    return GeoPlace(
      name: rawName.isNotEmpty ? rawName : display.split(',').first.trim(),
      displayName: display,
      latitude: double.parse(json['lat'].toString()),
      longitude: double.parse(json['lon'].toString()),
    );
  }

  /// Alamat ringkas (4 bagian pertama dari alamat lengkap).
  String get shortAddress {
    final parts = displayName.split(',').map((e) => e.trim()).toList();
    return parts.take(4).join(', ');
  }
}
