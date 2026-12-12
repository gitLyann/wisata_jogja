import 'package:flutter/material.dart';
import '../models/weather.dart';
import '../utils/helpers.dart';

class WeatherCard extends StatelessWidget {
  final WeatherData data;
  const WeatherCard({super.key, required this.data});

  // Text.rich (bukan Row) agar bisa turun baris di layar sempit / font besar.
  Widget _info(BuildContext context, IconData icon, String text) {
    return Text.rich(
      TextSpan(children: [
        WidgetSpan(alignment: PlaceholderAlignment.middle, child: Icon(icon, size: 18)),
        TextSpan(text: ' $text'),
      ]),
      style: Theme.of(context).textTheme.bodySmall,
    );
  }

  Widget _forecastDay(ThemeData theme, int i) {
    final f = data.daily[i];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Text(forecastDayLabel(i, f.date),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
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
              textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          if (f.rainChance != null)
            Text.rich(
              TextSpan(children: [
                const WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(Icons.water_drop, size: 12),
                ),
                TextSpan(text: ' ${f.rainChance}%'),
              ]),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
        ],
      ),
    );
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
              Text('Suhu tertinggi / terendah dan peluang hujan', style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              // Bila tiap hari mendapat lebar >= 64 dp, dibagi rata satu baris;
              // bila tidak (HP kecil / font besar), baris bisa digeser horizontal.
              LayoutBuilder(
                builder: (context, box) {
                  final n = data.daily.length;
                  final minDayWidth = 64 * MediaQuery.textScalerOf(context).scale(1.0);
                  if (box.maxWidth / n >= minDayWidth) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < n; i++) Expanded(child: _forecastDay(theme, i))
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < n; i++)
                          SizedBox(width: minDayWidth, child: _forecastDay(theme, i)),
                      ],
                    ),
                  );
                },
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
