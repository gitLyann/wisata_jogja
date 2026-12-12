import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../models/destination.dart';
import '../providers/destination_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/destination_list_tile.dart';

/// Peta interaktif (OpenStreetMap lewat flutter_map, tanpa API key).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _jogja = LatLng(-7.7956, 110.3695);
  final MapController _controller = MapController();
  String? _selectedId;

  Future<void> _locate() async {
    final p = context.read<DestinationProvider>();
    final ok = await p.locateMe();
    if (!mounted) return;
    if (ok && p.myLat != null && p.myLon != null) {
      _controller.move(LatLng(p.myLat!, p.myLon!), 13);
    } else {
      showSnack(context, p.locationError ?? 'Gagal mendapatkan lokasi');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DestinationProvider>();
    final items = p.filtered;
    final selected = _selectedId == null ? null : p.byId(_selectedId!);

    final markers = <Marker>[
      for (final d in items)
        Marker(
          point: LatLng(d.latitude, d.longitude),
          width: 44,
          height: 44,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => setState(() => _selectedId = d.id),
            child: Icon(Icons.location_on, size: 40, color: categoryColor(d.category)),
          ),
        ),
      if (p.hasLocation)
        Marker(
          point: LatLng(p.myLat!, p.myLon!),
          width: 26,
          height: 26,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Peta Destinasi')),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      floatingActionButton: FloatingActionButton.small(
        tooltip: 'Lokasi saya',
        onPressed: p.locating ? null : _locate,
        child: p.locating
            ? const SizedBox(
                width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.my_location),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: _jogja,
              initialZoom: 10.5,
              minZoom: 4,
              maxZoom: 18,
              onTap: (_, __) => setState(() => _selectedId = null),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kelompok1.wisata_jogja',
              ),
              MarkerLayer(markers: markers),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          if (selected != null)
            Positioned(
              left: 12,
              // HP: selebar layar. Tablet/landscape: kartu di kiri bawah, lebar 420.
              right: context.isCompact ? 12 : null,
              width: context.isCompact ? null : 420,
              bottom: 12,
              child: SafeArea(
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: DestinationListTile(
                    destination: selected,
                    distanceLabel: p.distanceLabel(selected),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.detail, arguments: selected.id),
                    trailing: const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(Icons.chevron_right),
                    ),
                  ),
                ),
              ),
            ),
          if (items.isEmpty)
            const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada destinasi untuk ditampilkan.'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
