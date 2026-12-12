/// Model cuaca dari REST API Open-Meteo.
class DailyForecast {
  final DateTime date;
  final int code;
  final double tempMax;
  final double tempMin;
  final int? rainChance; // peluang hujan (%), bisa kosong

  const DailyForecast({
    required this.date,
    required this.code,
    required this.tempMax,
    required this.tempMin,
    this.rainChance,
  });

  /// Mengubah objek `daily` dari JSON Open-Meteo (array sejajar per hari)
  /// menjadi daftar prakiraan per hari.
  static List<DailyForecast> listFromJson(Map<String, dynamic>? d) {
    final forecasts = <DailyForecast>[];
    if (d == null) return forecasts;
    final times = (d['time'] as List?) ?? [];
    final codes = (d['weather_code'] as List?) ?? [];
    final maxs = (d['temperature_2m_max'] as List?) ?? [];
    final mins = (d['temperature_2m_min'] as List?) ?? [];
    final rains = (d['precipitation_probability_max'] as List?) ?? [];
    for (var i = 0; i < times.length; i++) {
      // Hari dengan data kosong (null) dilewati agar tidak error.
      if (i >= codes.length || i >= maxs.length || i >= mins.length) break;
      if (codes[i] == null || maxs[i] == null || mins[i] == null) continue;
      forecasts.add(DailyForecast(
        date: DateTime.parse(times[i] as String),
        code: (codes[i] as num).toInt(),
        tempMax: (maxs[i] as num).toDouble(),
        tempMin: (mins[i] as num).toDouble(),
        rainChance:
            (i < rains.length && rains[i] != null) ? (rains[i] as num).toInt() : null,
      ));
    }
    return forecasts;
  }
}

class WeatherData {
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final int code;
  final List<DailyForecast> daily;

  const WeatherData({
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.code,
    required this.daily,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final cur = json['current'] as Map<String, dynamic>?;
    if (cur == null) {
      throw const FormatException('Data cuaca tidak lengkap');
    }
    final forecasts = DailyForecast.listFromJson(json['daily'] as Map<String, dynamic>?);
    return WeatherData(
      temperature: (cur['temperature_2m'] as num).toDouble(),
      feelsLike: (cur['apparent_temperature'] as num).toDouble(),
      humidity: (cur['relative_humidity_2m'] as num).toInt(),
      windSpeed: (cur['wind_speed_10m'] as num).toDouble(),
      code: (cur['weather_code'] as num).toInt(),
      daily: forecasts,
    );
  }
}
