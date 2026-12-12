import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/destination_provider.dart';
import '../providers/itinerary_provider.dart';
import '../services/reminder_service.dart';

Future<bool> confirmDialog(BuildContext context,
    {required String title, required String message, String okLabel = 'Ya'}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(okLabel)),
      ],
    ),
  );
  return res == true;
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> confirmLogout(BuildContext context) async {
  final ok = await confirmDialog(context,
      title: 'Keluar', message: 'Yakin ingin keluar dari akun?', okLabel: 'Keluar');
  if (!ok || !context.mounted) return;
  final dest = context.read<DestinationProvider>();
  final auth = context.read<AuthProvider>();
  final itin = context.read<ItineraryProvider>();
  final nav = Navigator.of(context);
  dest.clearUserData();
  itin.clear();
  // Pengingat milik akun ini tidak boleh muncul setelah keluar.
  await ReminderService.instance.cancelAll();
  await auth.logout();
  nav.pushNamedAndRemoveUntil(AppRoutes.root, (r) => false);
}
