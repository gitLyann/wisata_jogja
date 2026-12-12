import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../models/event_item.dart';
import '../providers/auth_provider.dart';
import '../providers/event_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/event_card.dart';
import '../widgets/state_views.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventProvider>().load();
    });
  }

  Future<void> _add() async {
    final result = await Navigator.pushNamed(context, AppRoutes.eventForm);
    if (!mounted) return;
    if (result is EventItem) showSnack(context, 'Event "${result.title}" disimpan');
  }

  Future<void> _edit(EventItem e) async {
    final result = await Navigator.pushNamed(context, AppRoutes.eventForm, arguments: e);
    if (!mounted) return;
    if (result is EventItem) showSnack(context, 'Perubahan disimpan');
  }

  Future<void> _delete(EventItem e) async {
    final ok = await confirmDialog(context,
        title: 'Hapus event', message: 'Hapus "${e.title}"?', okLabel: 'Hapus');
    if (!ok || !mounted) return;
    try {
      await context.read<EventProvider>().delete(e.id);
    } catch (err) {
      if (mounted) showSnack(context, 'Gagal menghapus: ${friendlyError(err)}');
    }
  }

  Future<void> _seed() async {
    final uid = context.read<AuthProvider>().user?.uid ?? '';
    try {
      await context.read<EventProvider>().seed(uid);
      if (mounted) showSnack(context, 'Event contoh ditambahkan');
    } catch (err) {
      if (mounted) showSnack(context, 'Gagal: ${friendlyError(err)}');
    }
  }

  void _showDetail(EventItem e) {
    final isAdmin = context.read<AuthProvider>().isAdmin;
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.event, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(formatDateRange(e.startAt, e.endAt))),
              ]),
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.place_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(e.location.isEmpty ? '-' : e.location)),
              ]),
              const SizedBox(height: 12),
              Text(e.description.isEmpty ? 'Tidak ada deskripsi.' : e.description),
              if (isAdmin) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _edit(e);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Ubah'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _delete(e);
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Hapus'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EventProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('Event & Budaya')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Tambah event'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(context.pagePadding, 12, context.pagePadding, 4),
              child: ResponsiveCenter(
                maxWidth: 560,
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Akan datang')),
                      ButtonSegment(value: true, label: Text('Semua')),
                    ],
                    selected: {p.showPast},
                    onSelectionChanged: (s) => p.setShowPast(s.first),
                  ),
                ),
              ),
            ),
            Expanded(child: _body(p, isAdmin)),
          ],
        ),
      ),
    );
  }

  Widget _body(EventProvider p, bool isAdmin) {
    if (p.loading && p.items.isEmpty) return const LoadingView(message: 'Memuat event...');
    if (p.error != null && p.items.isEmpty) {
      return ErrorView(message: p.error!, onRetry: p.load);
    }
    final list = p.visible;
    if (list.isEmpty) {
      return EmptyView(
        icon: Icons.event_busy,
        message: p.items.isEmpty
            ? (isAdmin
                ? 'Belum ada event. Tambahkan sendiri atau isi dengan data contoh.'
                : 'Belum ada event.')
            : 'Tidak ada event yang akan datang.',
        action: (p.items.isEmpty && isAdmin)
            ? FilledButton.icon(
                onPressed: _seed,
                icon: const Icon(Icons.download),
                label: const Text('Isi event contoh'),
              )
            : null,
      );
    }
    return RefreshIndicator(
      onRefresh: p.load,
      // 1 kolom di HP, 2 kolom di tablet / landscape.
      child: ResponsiveCenter(
        maxWidth: 1200,
        child: AdaptiveColumnsList(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(context.pagePadding, 4, context.pagePadding, 88),
          minItemWidth: 360,
          maxColumns: 2,
          itemCount: list.length,
          itemBuilder: (context, i) {
            final e = list[i];
            return EventCard(event: e, isPast: p.isPast(e), onTap: () => _showDetail(e));
          },
        ),
      ),
    );
  }
}
