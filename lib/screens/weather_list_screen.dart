import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../models/destination_weather.dart';
import '../providers/destination_provider.dart';
import '../services/weather_service.dart';
import '../utils/helpers.dart';
import '../widgets/state_views.dart';

/// Daftar cuaca seluruh destinasi dari REST API (Job 11):
/// FutureBuilder dengan loading, empty, error (coba lagi), dan tombol refresh.
class WeatherListScreen extends StatefulWidget {
  const WeatherListScreen({super.key});

  @override
  State<WeatherListScreen> createState() => _WeatherListScreenState();
}

class _WeatherListScreenState extends State<WeatherListScreen> {
  final WeatherService _service = WeatherService();
  late Future<List<DestinationWeather>> _future;

  @override
  void initState() {
    super.initState();
    // Future disimpan SATU KALI di initState(), bukan dipanggil di build().
    _future = _load();
  }

  Future<List<DestinationWeather>> _load() async {
    final items = context.read<DestinationProvider>().items;
    if (items.isEmpty) return [];
    final weathers = await _service.fetchMany(
      items.map((d) => d.latitude).toList(),
      items.map((d) => d.longitude).toList(),
    );
    final count = items.length < weathers.length ? items.length : weathers.length;
    return [
      for (var i = 0; i < count; i++)
        DestinationWeather(destination: items[i], weather: weathers[i]),
    ];
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuaca Destinasi'),
        actions: [
          IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: _reload),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<DestinationWeather>>(
          future: _future,
          builder: (context, snapshot) {
            // KONDISI 1: loading
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Mengambil data cuaca...');
            }
            // KONDISI 2: error
            if (snapshot.hasError) {
              return ErrorView(
                message: 'Gagal memuat data: ${friendlyError(snapshot.error!)}',
                onRetry: _reload,
              );
            }
            // KONDISI 3: empty
            final list = snapshot.data;
            if (list == null || list.isEmpty) {
              return const EmptyView(
                icon: Icons.cloud_off,
                message: 'Belum ada destinasi, jadi belum ada data cuaca.',
              );
            }
            // KONDISI 4: data tersedia
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final item = list[i];
                    final w = item.weather;
                    final rain = w.daily.isNotEmpty ? w.daily.first.rainChance : null;
                    final subtitle = StringBuffer(
                        '${weatherLabel(w.code)} - ${w.temperature.round()}\u00B0C');
                    if (rain != null) subtitle.write(' - peluang hujan $rain%');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: Icon(weatherIcon(w.code),
                            size: 32, color: Theme.of(context).colorScheme.primary),
                        title: Text(item.destination.name,
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(subtitle.toString()),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.weatherDetail,
                          arguments: item,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
