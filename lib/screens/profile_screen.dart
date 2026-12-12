import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';
import '../utils/responsive.dart';
import '../widgets/app_text_field.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _EditProfileDialog(
        initialName: auth.profile?.name ?? auth.displayName,
        initialPhone: auth.profile?.phone ?? '',
      ),
    );

    if (result == null || !context.mounted) return;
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

    // Ringkasan: avatar, nama, email, statistik.
    final summary = <Widget>[
      CircleAvatar(
        radius: context.isLandscape && context.isMedium ? 36 : 44,
        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(fontSize: 36)),
      ),
      const SizedBox(height: 12),
      Text(name, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
      Text(auth.user?.email ?? '', textAlign: TextAlign.center),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(child: _stat(context, Icons.map, '${dest.items.length}', 'Destinasi')),
          const SizedBox(width: 12),
          Expanded(
              child: _stat(context, Icons.bookmark, '${dest.wishlistCount}', 'Ingin dikunjungi')),
        ],
      ),
    ];

    // Detail akun & tombol aksi.
    final details = <Widget>[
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
              subtitle: Text((auth.profile?.phone ?? '').isEmpty ? '-' : auth.profile!.phone),
            ),
            ListTile(
              leading: const Icon(Icons.wc),
              title: const Text('Jenis kelamin'),
              subtitle: Text((auth.profile?.gender ?? '').isEmpty ? '-' : auth.profile!.gender),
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
              subtitle: Text(
                  (auth.profile?.newsletter ?? false) ? 'Berlangganan' : 'Tidak berlangganan'),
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
    ];

    Widget column(List<Widget> children) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: context.useTwoPane
                // Tablet / landscape: ringkasan di kiri, detail di kanan.
                ? ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 4, child: column(summary)),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: column(details)),
                      ],
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 500),
                    child: column([...summary, const SizedBox(height: 16), ...details]),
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

/// Dialog ubah profil berbentuk Form: nama & nomor telepon divalidasi
/// sebelum disimpan. Controller dimiliki State agar dibuang (dispose)
/// setelah dialog benar-benar tertutup.
class _EditProfileDialog extends StatefulWidget {
  final String initialName;
  final String initialPhone;
  const _EditProfileDialog({required this.initialName, required this.initialPhone});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameCtrl = TextEditingController(text: widget.initialName);
  late final _phoneCtrl = TextEditingController(text: widget.initialPhone);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, {'name': _nameCtrl.text.trim(), 'phone': _phoneCtrl.text.trim()});
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah profil'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: _nameCtrl,
                label: 'Nama',
                icon: Icons.person_outline,
                textInputAction: TextInputAction.next,
                validator: validateName,
              ),
              const SizedBox(height: 12),
              AppTextField(
                controller: _phoneCtrl,
                label: 'No. telepon (opsional)',
                hint: '08xxxxxxxxxx',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                maxLength: 15,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => validatePhone(v, required: false),
                onSubmitted: (_) => _save(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
