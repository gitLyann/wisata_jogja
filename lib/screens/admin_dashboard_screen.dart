import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../models/admin_stats.dart';
import '../models/destination.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../providers/event_provider.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/state_views.dart';

/// Dashboard statistik khusus admin: ringkasan angka, sebaran kategori,
/// destinasi terpopuler, minat pengguna (wishlist), dan hal yang perlu dilengkapi.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _remote = FirestoreService();
  List<UserSummary>? _users;
  String? _usersError;
  bool _loadingUsers = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final dest = context.read<DestinationProvider>();
    final events = context.read<EventProvider>();
    setState(() {
      _loadingUsers = true;
      _usersError = null;
    });
    await Future.wait([
      if (dest.items.isEmpty) dest.load(),
      events.load(),
      _loadUsers(),
    ]);
  }

  Future<void> _loadUsers() async {
    try {
      final users = await _remote.fetchUserSummaries();
      if (!mounted) return;
      setState(() {
        _users = users;
        _loadingUsers = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _usersError = friendlyError(e);
        _loadingUsers = false;
      });
    }
  }

  void _openDetail(Destination d) => Navigator.pushNamed(context, AppRoutes.detail, arguments: d.id);

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AuthProvider>().isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Akses ditolak')),
        body: const EmptyView(
          icon: Icons.lock_outline,
          message: 'Dashboard hanya dapat dibuka oleh admin.',
        ),
      );
    }

    final dest = context.watch<DestinationProvider>();
    final events = context.watch<EventProvider>();
    final stats = AdminStats.compute(
      destinations: dest.items,
      events: events.items,
      categories: kCategories,
      users: _users,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(tooltip: 'Muat ulang', icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: dest.loading && dest.items.isEmpty
              ? const LoadingView(message: 'Memuat data...')
              : ResponsiveCenter(
                  maxWidth: 1100,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(context.pagePadding),
                    children: [
                      _StatGrid(stats: stats, loadingUsers: _loadingUsers),
                      if (_usersError != null) ...[
                        const SizedBox(height: 12),
                        _UsersErrorCard(message: _usersError!, onRetry: _load),
                      ],
                      const SizedBox(height: 12),
                      _TwoColumns(children: [
                        _Section(
                          title: 'Jumlah destinasi per kategori',
                          child: _CategoryBars(data: stats.perCategory, total: stats.destinationCount),
                        ),
                        _Section(
                          title: 'Harga tiket',
                          child: _PriceSummary(stats: stats),
                        ),
                        _Section(
                          title: 'Rating tertinggi',
                          child: _DestinationRanking(
                            items: stats.topRated,
                            emptyText: 'Belum ada destinasi yang diulas.',
                            trailing: (d) => '★ ${d.rating.toStringAsFixed(1)}',
                            onTap: _openDetail,
                          ),
                        ),
                        _Section(
                          title: 'Paling banyak diulas',
                          child: _DestinationRanking(
                            items: stats.mostReviewed,
                            emptyText: 'Belum ada ulasan.',
                            trailing: (d) => '${d.reviewCount} ulasan',
                            onTap: _openDetail,
                          ),
                        ),
                        if (_users != null) ...[
                          _Section(
                            title: 'Paling diminati (masuk wishlist)',
                            child: _CountRanking(
                              items: stats.mostWishlisted,
                              unit: 'pengguna',
                              emptyText: 'Belum ada wishlist pengguna.',
                              onTap: _openDetail,
                            ),
                          ),
                          _Section(
                            title: 'Paling sering ditandai "sudah dikunjungi"',
                            child: _CountRanking(
                              items: stats.mostVisited,
                              unit: 'kunjungan',
                              emptyText: 'Belum ada kunjungan tercatat.',
                              onTap: _openDetail,
                            ),
                          ),
                          _Section(
                            title: 'Pengguna terbaru',
                            child: _NewestUsers(users: stats.newestUsers),
                          ),
                        ],
                        _Section(
                          title: 'Perlu dilengkapi (${stats.needsAttention.length})',
                          child: _NeedsAttention(items: stats.needsAttention, onTap: _openDetail),
                        ),
                      ]),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu angka ringkasan
// ---------------------------------------------------------------------------

class _StatGrid extends StatelessWidget {
  final AdminStats stats;
  final bool loadingUsers;
  const _StatGrid({required this.stats, required this.loadingUsers});

  @override
  Widget build(BuildContext context) {
    String users(int? v) => v == null ? (loadingUsers ? '...' : '-') : '$v';
    final tiles = [
      _StatTile(
        icon: Icons.place_outlined,
        label: 'Destinasi',
        value: '${stats.destinationCount}',
        note: '${stats.freeCount} gratis',
      ),
      _StatTile(
        icon: Icons.people_outline,
        label: 'Pengguna',
        value: users(stats.userCount),
        note: stats.adminCount == null ? null : '${stats.adminCount} admin',
      ),
      _StatTile(
        icon: Icons.person_add_alt,
        label: 'Pengguna baru',
        value: users(stats.newUsersLast7Days),
        note: '7 hari terakhir',
      ),
      _StatTile(
        icon: Icons.rate_review_outlined,
        label: 'Ulasan',
        value: '${stats.totalReviews}',
        note: '${stats.unreviewedCount} destinasi belum diulas',
      ),
      _StatTile(
        icon: Icons.star_outline,
        label: 'Rata-rata rating',
        value: stats.averageRating == 0 ? '-' : stats.averageRating.toStringAsFixed(1),
        note: 'dari 5',
      ),
      _StatTile(
        icon: Icons.event_outlined,
        label: 'Event mendatang',
        value: '${stats.upcomingEventCount}',
        note: 'dari ${stats.eventCount} event',
      ),
    ];
    return LayoutBuilder(builder: (context, box) {
      // 2 kolom di HP, 3 di tablet, 6 di layar lebar.
      final cols = box.maxWidth >= 1000 ? 6 : (box.maxWidth >= 600 ? 3 : 2);
      const gap = 10.0;
      final w = (box.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final t in tiles) SizedBox(width: w, child: t)],
      );
    });
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? note;
  const _StatTile({required this.icon, required this.label, required this.value, this.note});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label,
                    style: theme.textTheme.labelLarge?.copyWith(color: muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
            ]),
            const SizedBox(height: 6),
            Text(value,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (note != null)
              Text(note!,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tata letak bagian
// ---------------------------------------------------------------------------

/// Dua kolom di layar lebar, satu kolom di HP.
class _TwoColumns extends StatelessWidget {
  final List<Widget> children;
  const _TwoColumns({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 720) {
        return Column(children: [
          for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
        ]);
      }
      final left = <Widget>[], right = <Widget>[];
      for (var i = 0; i < children.length; i++) {
        (i.isEven ? left : right)
            .add(Padding(padding: const EdgeInsets.only(bottom: 12), child: children[i]));
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Column(children: left)),
          const SizedBox(width: 12),
          Expanded(child: Column(children: right)),
        ],
      );
    });
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _UsersErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _UsersErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: scheme.errorContainer,
      child: ListTile(
        leading: Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
        title: Text('Data pengguna tidak dapat dimuat',
            style: TextStyle(color: scheme.onErrorContainer)),
        subtitle: Text(
          '$message\nPastikan firestore.rules terbaru sudah dipublish.',
          style: TextStyle(color: scheme.onErrorContainer),
        ),
        trailing: TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Grafik batang kategori (satu warna; nilai ditulis langsung di samping batang)
// ---------------------------------------------------------------------------

class _CategoryBars extends StatelessWidget {
  final Map<String, int> data;
  final int total;
  const _CategoryBars({required this.data, required this.total});

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const Text('Belum ada destinasi.');
    final theme = Theme.of(context);
    final maxValue = data.values.fold<int>(0, (m, v) => v > m ? v : m);
    return Column(
      children: [
        for (final e in data.entries)
          Tooltip(
            message: '${e.key}: ${e.value} destinasi '
                '(${(e.value * 100 / total).round()}%)',
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 78,
                    child: Text(e.key,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  Expanded(
                    child: LayoutBuilder(builder: (context, box) {
                      final frac = maxValue == 0 ? 0.0 : e.value / maxValue;
                      return Stack(children: [
                        // Lintasan tipis sebagai garis dasar yang samar.
                        Container(
                          height: 14,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          height: 14,
                          width: box.maxWidth * frac,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ]);
                    }),
                  ),
                  SizedBox(
                    width: 32,
                    child: Text('${e.value}',
                        textAlign: TextAlign.right,
                        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PriceSummary extends StatelessWidget {
  final AdminStats stats;
  const _PriceSummary({required this.stats});

  @override
  Widget build(BuildContext context) {
    final paid = stats.destinationCount - stats.freeCount;
    Widget row(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
        );
    return Column(children: [
      row(Icons.money_off, 'Destinasi gratis', '${stats.freeCount}'),
      row(Icons.confirmation_number_outlined, 'Destinasi berbayar', '$paid'),
      row(Icons.payments_outlined, 'Rata-rata tiket berbayar',
          paid == 0 ? '-' : formatRupiah(stats.averagePaidPrice)),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Daftar peringkat
// ---------------------------------------------------------------------------

class _RankTile extends StatelessWidget {
  final int rank;
  final String title;
  final String? subtitle;
  final String trailing;
  final VoidCallback? onTap;
  const _RankTile(
      {required this.rank, required this.title, this.subtitle, required this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      leading: CircleAvatar(
        radius: 13,
        backgroundColor: theme.colorScheme.secondaryContainer,
        child: Text('$rank',
            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSecondaryContainer)),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(trailing, style: theme.textTheme.labelLarge),
      onTap: onTap,
    );
  }
}

class _DestinationRanking extends StatelessWidget {
  final List<Destination> items;
  final String emptyText;
  final String Function(Destination) trailing;
  final ValueChanged<Destination> onTap;
  const _DestinationRanking(
      {required this.items, required this.emptyText, required this.trailing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Text(emptyText);
    return Column(children: [
      for (var i = 0; i < items.length; i++)
        _RankTile(
          rank: i + 1,
          title: items[i].name,
          subtitle: items[i].category,
          trailing: trailing(items[i]),
          onTap: () => onTap(items[i]),
        ),
    ]);
  }
}

class _CountRanking extends StatelessWidget {
  final List<RankedDestination> items;
  final String unit;
  final String emptyText;
  final ValueChanged<Destination> onTap;
  const _CountRanking(
      {required this.items, required this.unit, required this.emptyText, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Text(emptyText);
    return Column(children: [
      for (var i = 0; i < items.length; i++)
        _RankTile(
          rank: i + 1,
          title: items[i].destination.name,
          subtitle: items[i].destination.category,
          trailing: '${items[i].count} $unit',
          onTap: () => onTap(items[i].destination),
        ),
    ]);
  }
}

class _NewestUsers extends StatelessWidget {
  final List<UserSummary> users;
  const _NewestUsers({required this.users});

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) return const Text('Belum ada pengguna.');
    return Column(children: [
      for (final u in users)
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          leading: CircleAvatar(
            radius: 14,
            child: Text(u.name.isNotEmpty ? u.name[0].toUpperCase() : '?'),
          ),
          title: Text(u.name.isEmpty ? '(tanpa nama)' : (u.isAdmin ? '${u.name} (Admin)' : u.name),
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(u.email, maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Text(formatDateLong(u.createdAt), style: Theme.of(context).textTheme.bodySmall),
        ),
    ]);
  }
}

class _NeedsAttention extends StatelessWidget {
  final List<Destination> items;
  final ValueChanged<Destination> onTap;
  const _NeedsAttention({required this.items, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Text('Semua destinasi sudah lengkap.');
    final shown = items.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final d in shown)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            leading: const Icon(Icons.info_outline, size: 20),
            title: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text([
              if (d.reviewCount == 0) 'belum ada ulasan',
              if (d.imageUrl.trim().isEmpty) 'tanpa gambar',
            ].join(' · ')),
            onTap: () => onTap(d),
          ),
        if (items.length > shown.length)
          Text('+${items.length - shown.length} lainnya',
              style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
