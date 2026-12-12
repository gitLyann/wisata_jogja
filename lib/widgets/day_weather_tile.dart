import 'package:flutter/material.dart';
import '../models/weather.dart';
import '../services/weather_service.dart';
import '../utils/helpers.dart';

/// Prakiraan cuaca untuk satu hari rencana perjalanan (REST API Open-Meteo).
/// Lokasi = destinasi pertama hari itu. Beri `key` berisi lokasi + tanggal agar
/// data diambil ulang hanya ketika lokasi/tanggal berubah.
class DayWeatherTile extends StatefulWidget {
  final double latitude;
  final double longitude;
  final DateTime date;
  final String placeName;
  final WeatherService? service;

  const DayWeatherTile({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.date,
    required this.placeName,
    this.service,
  });

  @override
  State<DayWeatherTile> createState() => _DayWeatherTileState();
}

class _DayWeatherTileState extends State<DayWeatherTile> {
  late final WeatherService _service = widget.service ?? WeatherService();
  Future<List<DailyForecast>>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (!WeatherService.inForecastRange(widget.date)) return;
    _future = _service.fetchDaily(widget.latitude, widget.longitude, start: widget.date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;

    if (_future == null) {
      final today = DateTime.now();
      final isPast = DateTime(widget.date.year, widget.date.month, widget.date.day)
          .isBefore(DateTime(today.year, today.month, today.day));
      return _frame(
        context,
        icon: Icons.cloud_off_outlined,
        child: Text(
          isPast
              ? 'Tanggal sudah lewat, prakiraan cuaca tidak tersedia.'
              : 'Prakiraan cuaca muncul mulai ${WeatherService.maxForecastDays} hari sebelum tanggal ini.',
          style: small,
        ),
      );
    }

    return FutureBuilder<List<DailyForecast>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _frame(
            context,
            icon: Icons.cloud_sync_outlined,
            child: Row(children: [
              const SizedBox(
                  width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 8),
              Expanded(child: Text('Memuat prakiraan cuaca...', style: small)),
            ]),
          );
        }
        if (snap.hasError) {
          return _frame(
            context,
            icon: Icons.error_outline,
            child: Row(children: [
              Expanded(child: Text(friendlyError(snap.error!), style: small)),
              TextButton(
                onPressed: () => setState(_load),
                child: const Text('Coba lagi'),
              ),
            ]),
          );
        }
        final list = snap.data ?? const <DailyForecast>[];
        if (list.isEmpty) {
          return _frame(context,
              icon: Icons.cloud_off_outlined,
              child: Text('Prakiraan cuaca tidak tersedia.', style: small));
        }
        final f = list.first;
        final rain = f.rainChance == null ? '' : ' · hujan ${f.rainChance}%';
        final warn = (f.rainChance ?? 0) >= 60 || f.code >= 61;
        return _frame(
          context,
          icon: weatherIcon(f.code),
          iconColor: warn ? theme.colorScheme.error : theme.colorScheme.primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${weatherLabel(f.code)} · ${f.tempMin.round()}-${f.tempMax.round()}°C$rain',
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text('Sekitar ${widget.placeName}', style: small),
              const SizedBox(height: 2),
              Text(dayWeatherAdvice(f), style: small),
            ],
          ),
        );
      },
    );
  }

  Widget _frame(BuildContext context,
      {required IconData icon, Color? iconColor, required Widget child}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: iconColor ?? scheme.outline),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}
