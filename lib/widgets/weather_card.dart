import 'package:flutter/material.dart';
import '../models/weather.dart';
import '../utils/helpers.dart';

class WeatherCard extends StatelessWidget {
  final WeatherData data;
  const WeatherCard({super.key, required this.data});

  Widget _info(BuildContext context, IconData icon, String text) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18),
      const SizedBox(width: 4),
      Text(text, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(weatherIcon(data.code), size: 48, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${data.temperature.round()}°C', style: theme.textTheme.headlineMedium),
                      Text(weatherLabel(data.code)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _info(context, Icons.thermostat, 'Terasa ${data.feelsLike.round()}°C'),
                _info(context, Icons.water_drop, 'Lembap ${data.humidity}%'),
                _info(context, Icons.air, 'Angin ${data.windSpeed.round()} km/j'),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.tips_and_updates,
                      size: 20, color: theme.colorScheme.onPrimaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      weatherAdvice(data),
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onPrimaryContainer),
                    ),
                  ),
                ],
              ),
            ),
            if (data.daily.isNotEmpty) ...[
              const Divider(height: 24),
              Text('Prakiraan ${data.daily.length} hari', style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text('Suhu tertinggi / terendah dan peluang hujan',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(data.daily.length, (i) {
                  final f = data.daily[i];
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        children: [
                          Text(forecastDayLabel(i, f.date),
                              style: theme.textTheme.labelMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Icon(weatherIcon(f.code), size: 28, color: theme.colorScheme.primary),
                          const SizedBox(height: 4),
                          Text(weatherLabel(f.code),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall),
                          const SizedBox(height: 4),
                          Text('${f.tempMax.round()}° / ${f.tempMin.round()}°',
                              style: theme.textTheme.bodySmall),
                          if (f.rainChance != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.water_drop, size: 12),
                                const SizedBox(width: 2),
                                Text('${f.rainChance}%', style: theme.textTheme.labelSmall),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text('Prakiraan harian tidak tersedia', style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
