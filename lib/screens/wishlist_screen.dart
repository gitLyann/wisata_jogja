import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../widgets/destination_list_tile.dart';
import '../widgets/state_views.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DestinationProvider>();
    final uid = context.read<AuthProvider>().user?.uid;
    final items = p.wishlistItems;

    return Scaffold(
      appBar: AppBar(title: const Text('Ingin Dikunjungi')),
      body: SafeArea(
        child: items.isEmpty
            ? const EmptyView(
                icon: Icons.bookmark_border,
                message: 'Belum ada destinasi di daftar ini.\nTekan ikon penanda di beranda untuk menambahkan.',
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final d = items[i];
                      return Dismissible(
                        key: ValueKey(d.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) async {
                          if (uid == null) return;
                          try {
                            await context.read<DestinationProvider>().toggleWishlist(uid, d.id);
                          } catch (e) {
                            if (context.mounted) {
                              showSnack(context, 'Gagal menghapus: ${friendlyError(e)}');
                            }
                          }
                        },
                        child: DestinationListTile(
                          destination: d,
                          onTap: () =>
                              Navigator.pushNamed(context, AppRoutes.detail, arguments: d.id),
                          trailing: const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(Icons.chevron_right),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
      ),
    );
  }
}
