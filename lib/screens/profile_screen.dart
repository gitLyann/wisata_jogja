import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final nameCtrl = TextEditingController(text: auth.profile?.name ?? auth.displayName);
    final phoneCtrl = TextEditingController(text: auth.profile?.phone ?? '');

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah profil'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'No. telepon'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, {'name': nameCtrl.text, 'phone': phoneCtrl.text}),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();

    if (result == null || !context.mounted) return;
    if ((result['name'] ?? '').trim().isEmpty) {
      showSnack(context, 'Nama tidak boleh kosong');
      return;
    }
    final ok = await auth.updateProfile(result['name']!, result['phone'] ?? '');
    if (context.mounted) {
      showSnack(context, ok ? 'Profil diperbarui' : (auth.error ?? 'Gagal menyimpan'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dest = context.watch<DestinationProvider>();
    final theme = Theme.of(context);
    final name = auth.displayName;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CircleAvatar(
                    radius: 44,
                    child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 36)),
                  ),
                  const SizedBox(height: 12),
                  Text(name,
                      textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                  Text(auth.user?.email ?? '', textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: _stat(context, Icons.map, '${dest.items.length}', 'Destinasi')),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _stat(
                              context, Icons.bookmark, '${dest.wishlistCount}', 'Ingin dikunjungi')),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    margin: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.verified_user_outlined),
                          title: const Text('Peran'),
                          subtitle: Text(auth.isAdmin ? 'Admin' : 'Pengguna'),
                        ),
                        ListTile(
                          leading: const Icon(Icons.phone),
                          title: const Text('No. telepon'),
                          subtitle: Text((auth.profile?.phone ?? '').isEmpty
                              ? '-'
                              : auth.profile!.phone),
                        ),
                        ListTile(
                          leading: const Icon(Icons.wc),
                          title: const Text('Jenis kelamin'),
                          subtitle: Text((auth.profile?.gender ?? '').isEmpty
                              ? '-'
                              : auth.profile!.gender),
                        ),
                        ListTile(
                          leading: const Icon(Icons.cake_outlined),
                          title: const Text('Tanggal lahir'),
                          subtitle: Text(formatDateLong(auth.profile?.birthDate ?? 0)),
                        ),
                        ListTile(
                          leading: const Icon(Icons.favorite_border),
                          title: const Text('Kategori wisata favorit'),
                          subtitle: Text((auth.profile?.favoriteCategory ?? '').isEmpty
                              ? '-'
                              : auth.profile!.favoriteCategory),
                        ),
                        ListTile(
                          leading: const Icon(Icons.mail_outline),
                          title: const Text('Info event lewat email'),
                          subtitle: Text((auth.profile?.newsletter ?? false)
                              ? 'Berlangganan'
                              : 'Tidak berlangganan'),
                        ),
                        ListTile(
                          leading: const Icon(Icons.event),
                          title: const Text('Bergabung sejak'),
                          subtitle: Text(formatDate(auth.profile?.createdAt ?? 0)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => _edit(context),
                    icon: const Icon(Icons.edit),
                    label: const Text('Ubah profil'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.changePassword),
                    icon: const Icon(Icons.password),
                    label: const Text('Ubah kata sandi'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => confirmLogout(context),
                    icon: const Icon(Icons.logout),
                    label: const Text('Keluar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, IconData icon, String value, String label) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 4),
            Text(value, style: theme.textTheme.titleLarge),
            Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
