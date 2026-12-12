import 'package:flutter/material.dart';
import '../config/app_routes.dart';
import '../models/destination_weather.dart';
import '../utils/helpers.dart';
import '../widgets/weather_card.dart';

/// Detail cuaca satu destinasi. Halaman ini TIDAK memanggil API lagi:
/// objek DestinationWeather sudah lengkap dari daftar (dikirim lewat arguments).
class WeatherDetailScreen extends StatelessWidget {
  const WeatherDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final item = ModalRoute.of(context)!.settings.arguments as DestinationWeather;
    final d = item.destination;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(d.name, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Icon(categoryIcon(d.category), color: categoryColor(d.category)),
                    const SizedBox(width: 8),
                    Text(d.category, style: theme.textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: 4),
                Text(d.address, style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                WeatherCard(data: item.weather),
                const SizedBox(height: 8),
                Text('Sumber data: Open-Meteo (REST API)', style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.detail, arguments: d.id),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('Lihat detail destinasi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
