import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/state_views.dart';
import '../widgets/wishlist_edit_sheet.dart';
import '../widgets/wishlist_entry_card.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  int _filter = 0; // 0 semua, 1 belum dikunjungi, 2 sudah dikunjungi

  String? get _uid => context.read<AuthProvider>().user?.uid;

  Future<void> _toggleVisited(WishlistEntry e) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await context
          .read<DestinationProvider>()
          .updateWishlistItem(uid, e.item.copyWith(visited: !e.item.visited));
    } catch (err) {
      if (mounted) showSnack(context, 'Gagal memperbarui: ${friendlyError(err)}');
    }
  }

  Future<void> _edit(WishlistEntry e) async {
    final result = await showWishlistEditSheet(context, item: e.item, title: e.destination.name);
    if (result == null || !mounted) return;
    final uid = _uid;
    if (uid == null) return;
    try {
      await context.read<DestinationProvider>().updateWishlistItem(uid, result);
      if (mounted) showSnack(context, 'Catatan & rencana disimpan');
    } catch (err) {
      if (mounted) showSnack(context, 'Gagal menyimpan: ${friendlyError(err)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DestinationProvider>();
    final all = p.wishlistEntries;
    final visitedCount = all.where((e) => e.item.visited).length;
    final entries = all.where((e) {
      if (_filter == 1) return !e.item.visited;
      if (_filter == 2) return e.item.visited;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Ingin Dikunjungi')),
      body: SafeArea(
        child: all.isEmpty
            ? const EmptyView(
                icon: Icons.bookmark_border,
                message:
                    'Belum ada destinasi di daftar ini.\nTekan ikon penanda di beranda untuk menambahkan.',
              )
            : ResponsiveCenter(
                maxWidth: 1200,
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(context.pagePadding, 12, context.pagePadding, 4),
                      child: ResponsiveCenter(
                        maxWidth: 560,
                        child: SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<int>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(value: 0, label: Text('Semua (${all.length})')),
                              ButtonSegment(
                                  value: 1, label: Text('Belum (${all.length - visitedCount})')),
                              ButtonSegment(value: 2, label: Text('Sudah ($visitedCount)')),
                            ],
                            selected: {_filter},
                            onSelectionChanged: (s) => setState(() => _filter = s.first),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: entries.isEmpty
                          ? const EmptyView(
                              icon: Icons.filter_alt_off,
                              message: 'Tidak ada destinasi pada filter ini.')
                          // 1 kolom di HP, 2 kolom di tablet / landscape.
                          : AdaptiveColumnsList(
                              padding: EdgeInsets.symmetric(
                                  horizontal: context.pagePadding, vertical: 12),
                              minItemWidth: 360,
                              maxColumns: 2,
                              itemCount: entries.length,
                              itemBuilder: (context, i) {
                                final e = entries[i];
                                return Dismissible(
                                  key: ValueKey(e.destination.id),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    color: Colors.red,
                                    child: const Icon(Icons.delete, color: Colors.white),
                                  ),
                                  onDismissed: (_) async {
                                    final uid = _uid;
                                    if (uid == null) return;
                                    try {
                                      await context
                                          .read<DestinationProvider>()
                                          .toggleWishlist(uid, e.destination.id);
                                    } catch (err) {
                                      if (context.mounted) {
                                        showSnack(
                                            context, 'Gagal menghapus: ${friendlyError(err)}');
                                      }
                                    }
                                  },
                                  child: WishlistEntryCard(
                                    entry: e,
                                    onTap: () => Navigator.pushNamed(context, AppRoutes.detail,
                                        arguments: e.destination.id),
                                    onToggleVisited: () => _toggleVisited(e),
                                    onEdit: () => _edit(e),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
