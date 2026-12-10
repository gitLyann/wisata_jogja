import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../models/destination.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../widgets/app_drawer.dart';
import '../widgets/destination_card.dart';
import '../widgets/destination_list_tile.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/state_views.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final dest = context.read<DestinationProvider>();
    final auth = context.read<AuthProvider>();
    final uid = auth.user?.uid;
    await auth.refreshProfile(); // memperbarui role (mis. baru dijadikan admin)
    await dest.load();
    if (uid != null) await dest.loadWishlist(uid);
  }

  Future<void> _openForm() async {
    final result = await Navigator.pushNamed(context, AppRoutes.form);
    if (!mounted) return;
    if (result is Destination) showSnack(context, '"${result.name}" berhasil disimpan');
  }

  void _openDetail(Destination d) {
    Navigator.pushNamed(context, AppRoutes.detail, arguments: d.id);
  }

  Future<void> _toggleFav(Destination d) async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    try {
      await context.read<DestinationProvider>().toggleWishlist(uid, d.id);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal memperbarui wishlist: ${friendlyError(e)}');
    }
  }

  Future<void> _seed() async {
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    try {
      await context.read<DestinationProvider>().seed(uid);
      if (mounted) showSnack(context, 'Data contoh berhasil ditambahkan');
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal: ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DestinationProvider>();
    final settings = context.watch<SettingsProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('WisataJogja'),
        actions: [
          IconButton(
            tooltip: 'Urutkan & filter',
            icon: Badge(
              isLabelVisible: p.hasActiveFilter,
              smallSize: 8,
              child: const Icon(Icons.tune),
            ),
            onPressed: () => showFilterSheet(context),
          ),
          IconButton(
            tooltip: settings.isGrid ? 'Tampilan daftar' : 'Tampilan grid',
            icon: Icon(settings.isGrid ? Icons.view_list : Icons.grid_view),
            onPressed: () => settings.setGrid(!settings.isGrid),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _openForm,
              icon: const Icon(Icons.add_location_alt),
              label: const Text('Tambah'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: TextField(
                controller: _searchCtrl,
                onChanged: p.setQuery,
                decoration: InputDecoration(
                  hintText: 'Cari destinasi atau alamat...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchCtrl.clear();
                            p.setQuery('');
                          },
                        ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: ['Semua', ...kCategories]
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c),
                            selected: p.category == c,
                            onSelected: (_) => p.setCategory(c),
                          ),
                        ))
                    .toList(),
              ),
            ),
            if (p.hasActiveFilter)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      if (p.sort != SortOption.nameAsc)
                        InputChip(
                          avatar: const Icon(Icons.sort, size: 16),
                          label: Text(p.sort.label),
                          onDeleted: () => p.setSort(SortOption.nameAsc),
                        ),
                      if (p.priceFilter != PriceFilter.all)
                        InputChip(
                          avatar: const Icon(Icons.sell_outlined, size: 16),
                          label: Text(p.priceFilter.label),
                          onDeleted: () => p.setPriceFilter(PriceFilter.all),
                        ),
                    ],
                  ),
                ),
              ),
            if (p.usingCache)
              Container(
                width: double.infinity,
                color: Colors.amber.shade100,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: const Row(
                  children: [
                    Icon(Icons.cloud_off, size: 18, color: Colors.black87),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('Mode offline: menampilkan data dari cache lokal',
                          style: TextStyle(color: Colors.black87, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            Expanded(child: _buildBody(p, settings)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(DestinationProvider p, SettingsProvider settings) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    if (p.loading && p.items.isEmpty) {
      return const LoadingView(message: 'Memuat destinasi...');
    }
    if (p.error != null && p.items.isEmpty) {
      return ErrorView(message: p.error!, onRetry: _load);
    }
    final list = p.filtered;
    if (list.isEmpty) {
      return EmptyView(
        icon: Icons.map_outlined,
        message: p.items.isEmpty
            ? (isAdmin
                ? 'Belum ada destinasi. Tambahkan sendiri atau isi dengan data contoh.'
                : 'Belum ada destinasi. Hubungi admin untuk menambahkan data.')
            : 'Tidak ada destinasi yang cocok.',
        action: (p.items.isEmpty && isAdmin)
            ? FilledButton.icon(
                onPressed: _seed,
                icon: const Icon(Icons.download),
                label: const Text('Isi data contoh'),
              )
            : null,
      );
    }

    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0).toDouble();

    return RefreshIndicator(
      onRefresh: _load,
      child: settings.isGrid
          ? GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
              // Jumlah kolom menyesuaikan lebar layar secara otomatis.
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 230 + (scale - 1) * 70,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final d = list[i];
                return DestinationCard(
                  destination: d,
                  isFavorite: p.isWishlisted(d.id),
                  onTap: () => _openDetail(d),
                  onFavorite: () => _toggleFav(d),
                  distanceLabel: p.distanceLabel(d),
                );
              },
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 88),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final d = list[i];
                    return DestinationListTile(
                      destination: d,
                      onTap: () => _openDetail(d),
                      distanceLabel: p.distanceLabel(d),
                      trailing: IconButton(
                        tooltip: 'Ingin dikunjungi',
                        icon: Icon(p.isWishlisted(d.id) ? Icons.bookmark : Icons.bookmark_border),
                        onPressed: () => _toggleFav(d),
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}
