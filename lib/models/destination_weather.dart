import 'destination.dart';
import 'weather.dart';

/// Pasangan destinasi dan data cuacanya (hasil REST API), untuk halaman daftar cuaca.
class DestinationWeather {
  final Destination destination;
  final WeatherData weather;
  const DestinationWeather({required this.destination, required this.weather});
}
