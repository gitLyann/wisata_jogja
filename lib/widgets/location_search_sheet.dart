import 'package:flutter/material.dart';
import '../models/geo_place.dart';
import '../services/geocoding_service.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';

/// Bottom sheet pencarian lokasi. Mengembalikan GeoPlace lewat Navigator.pop.
class LocationSearchSheet extends StatefulWidget {
  final String initialQuery;
  const LocationSearchSheet({super.key, this.initialQuery = ''});

  @override
  State<LocationSearchSheet> createState() => _LocationSearchSheetState();
}

class _LocationSearchSheetState extends State<LocationSearchSheet> {
  final _service = GeocodingService();
  late final TextEditingController _ctrl;
  bool _loading = false;
  String? _error;
  List<GeoPlace>? _results;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final q = _ctrl.text.trim();
    if (q.length < 3) {
      setState(() => _error = 'Ketik minimal 3 huruf');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await _service.search(q);
      if (!mounted) return;
      setState(() {
        _results = r;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final short = context.sheetHeight(0.7) < 300;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        // Dikurangi tinggi keyboard agar tidak terpotong, terutama di landscape.
        height: context.sheetHeight(0.7),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cari lokasi destinasi', style: theme.textTheme.titleMedium),
              // Contoh pencarian disembunyikan bila layar pendek (landscape + keyboard).
              if (!short) ...[
                const SizedBox(height: 4),
                Text('Contoh: "Tebing Breksi Sleman" atau "Pantai Parangtritis"',
                    style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'Nama tempat...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: _search,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _buildResults(theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResults(ThemeData theme) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(child: Text(_error!, textAlign: TextAlign.center));
    }
    final r = _results;
    if (r == null) {
      return const Center(child: Text('Hasil pencarian akan muncul di sini.'));
    }
    if (r.isEmpty) {
      return const Center(
        child: Text(
            'Tidak ditemukan.\nCoba tambahkan nama kota/kecamatan,\natau isi koordinat manual.',
            textAlign: TextAlign.center),
      );
    }
    return ListView.separated(
      itemCount: r.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final p = r[i];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.place_outlined),
          title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(p.displayName, maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.pop(context, p),
        );
      },
    );
  }
}
