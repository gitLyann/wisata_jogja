import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/destination_provider.dart';
import '../providers/settings_provider.dart';
import '../services/reminder_service.dart';
import '../utils/dialogs.dart';
import '../utils/helpers.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleReminders(BuildContext context, bool on) async {
    final s = context.read<SettingsProvider>();
    final reminders = ReminderService.instance;
    if (!on) {
      await s.setReminders(false);
      await reminders.cancelAll();
      if (context.mounted) showSnack(context, 'Pengingat dimatikan');
      return;
    }
    if (!reminders.supported) {
      showSnack(context, 'Pengingat hanya tersedia di aplikasi Android (bukan versi web).');
      return;
    }
    final granted = await reminders.requestPermission();
    if (!context.mounted) return;
    if (!granted) {
      showSnack(context, 'Izin notifikasi ditolak. Aktifkan lewat Pengaturan HP > Aplikasi.');
      return;
    }
    // Jadwal dibuat otomatis oleh ReminderSync begitu nilai ini berubah.
    await s.setReminders(true);
    if (context.mounted) showSnack(context, 'Pengingat aktif');
  }

  Future<void> _testNotification(BuildContext context) async {
    final reminders = ReminderService.instance;
    if (!reminders.supported) {
      showSnack(context, 'Notifikasi hanya tersedia di Android');
      return;
    }
    await reminders.showTest();
    final count = await reminders.pendingCount();
    if (context.mounted) showSnack(context, 'Notifikasi uji dikirim. Terjadwal: $count pengingat.');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Tema', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                    ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                  ],
                  selected: {s.themeMode},
                  onSelectionChanged: (set) => s.setTheme(set.first),
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilan grid di beranda'),
                  subtitle: const Text('Matikan untuk tampilan daftar'),
                  value: s.isGrid,
                  onChanged: s.setGrid,
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Pengingat perjalanan'),
                  subtitle: const Text(
                      'Notifikasi H-1 (19.00) dan hari-H (07.00) untuk tanggal rencana '
                      'di "Ingin dikunjungi" dan Rencana Perjalanan'),
                  value: s.remindersOn,
                  onChanged: (v) => _toggleReminders(context, v),
                ),
                if (s.remindersOn)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notification_add_outlined),
                    title: const Text('Kirim notifikasi uji'),
                    subtitle: const Text('Memastikan notifikasi muncul di perangkat ini'),
                    onTap: () => _testNotification(context),
                  ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_sweep),
                  title: const Text('Hapus cache lokal'),
                  subtitle: const Text('Menghapus salinan data SQLite di perangkat'),
                  onTap: () async {
                    final ok = await confirmDialog(context,
                        title: 'Hapus cache',
                        message: 'Data akan dimuat ulang dari Firestore. Lanjutkan?',
                        okLabel: 'Hapus');
                    if (!ok || !context.mounted) return;
                    try {
                      await context.read<DestinationProvider>().clearCache();
                      if (context.mounted) showSnack(context, 'Cache dihapus');
                    } catch (e) {
                      if (context.mounted) showSnack(context, 'Gagal: ${friendlyError(e)}');
                    }
                  },
                ),
                const Divider(),
                const SizedBox(height: 8),
                Text('Tentang aplikasi', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                const Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'WisataJogja v1.0.0\n'
                      'Proyek Akhir Pengembangan Aplikasi Mobile (TIN6145).\n\n'
                      'Layanan cloud: Firebase sebagai BaaS (Backend as a Service) '
                      'pada public cloud - Authentication & Cloud Firestore.\n'
                      'Data cuaca: Open-Meteo REST API (HTTPS).',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
