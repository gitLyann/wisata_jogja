import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../models/itinerary.dart';
import '../providers/auth_provider.dart';
import '../providers/itinerary_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/state_views.dart';

class ItineraryListScreen extends StatefulWidget {
  const ItineraryListScreen({super.key});

  @override
  State<ItineraryListScreen> createState() => _ItineraryListScreenState();
}

class _ItineraryListScreenState extends State<ItineraryListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    await context.read<ItineraryProvider>().load(uid);
  }

  Future<void> _open([Itinerary? it]) async {
    final result = await Navigator.pushNamed(context, AppRoutes.itineraryEdit, arguments: it);
    if (!mounted) return;
    if (result is Itinerary) showSnack(context, 'Rencana "${result.title}" disimpan');
  }

  Future<void> _delete(Itinerary it) async {
    final ok = await confirmDialog(context,
        title: 'Hapus rencana', message: 'Hapus "${it.title}"?', okLabel: 'Hapus');
    if (!ok || !mounted) return;
    final uid = context.read<AuthProvider>().user?.uid;
    if (uid == null) return;
    try {
      await context.read<ItineraryProvider>().delete(uid, it.id);
    } catch (e) {
      if (mounted) showSnack(context, 'Gagal menghapus: ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ItineraryProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Rencana Perjalanan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: const Text('Buat rencana'),
      ),
      body: SafeArea(child: _body(p)),
    );
  }

  Widget _body(ItineraryProvider p) {
    if (p.loading && p.items.isEmpty) return const LoadingView(message: 'Memuat rencana...');
    if (p.error != null && p.items.isEmpty) {
      return ErrorView(message: p.error!, onRetry: _load);
    }
    if (p.items.isEmpty) {
      return const EmptyView(
        icon: Icons.route,
        message: 'Belum ada rencana perjalanan.\nSusun rencana 1-3 hari dari destinasi favoritmu.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      // 1 kolom di HP, 2 kolom di tablet / landscape.
      child: ResponsiveCenter(
        maxWidth: 1200,
        child: AdaptiveColumnsList(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(context.pagePadding, 12, context.pagePadding, 88),
          minItemWidth: 360,
          maxColumns: 2,
          itemCount: p.items.length,
          itemBuilder: (context, i) {
            final it = p.items[i];
            final info = StringBuffer('${it.days} hari - ${it.totalItems} destinasi');
            if (it.startDate > 0) info.write('\nMulai ${formatDateLong(it.startDate)}');
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                isThreeLine: it.startDate > 0,
                leading: const CircleAvatar(child: Icon(Icons.route)),
                title: Text(it.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(info.toString()),
                trailing: IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(it),
                ),
                onTap: () => _open(it),
              ),
            );
          },
        ),
      ),
    );
  }
}
