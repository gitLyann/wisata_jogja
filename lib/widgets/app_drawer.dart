import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../utils/dialogs.dart';

/// Navigasi samping (Drawer) dipakai di beranda.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _go(BuildContext context, String route) {
    Navigator.pop(context); // tutup drawer
    Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = auth.displayName;
    final email = auth.user?.email ?? '';
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  UserAccountsDrawerHeader(
                    accountName: Text(auth.isAdmin ? '$name (Admin)' : name),
                    accountEmail: Text(email),
                    currentAccountPicture: CircleAvatar(
                      child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.home),
                    title: const Text('Beranda'),
                    onTap: () => Navigator.pop(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.map),
                    title: const Text('Peta Destinasi'),
                    onTap: () => _go(context, AppRoutes.map),
                  ),
                  ListTile(
                    leading: const Icon(Icons.wb_sunny_outlined),
                    title: const Text('Cuaca Destinasi'),
                    onTap: () => _go(context, AppRoutes.weatherList),
                  ),
                  ListTile(
                    leading: const Icon(Icons.event),
                    title: const Text('Event & Budaya'),
                    onTap: () => _go(context, AppRoutes.events),
                  ),
                  ListTile(
                    leading: const Icon(Icons.route),
                    title: const Text('Rencana Perjalanan'),
                    onTap: () => _go(context, AppRoutes.itineraries),
                  ),
                  ListTile(
                    leading: const Icon(Icons.bookmark),
                    title: const Text('Ingin Dikunjungi'),
                    onTap: () => _go(context, AppRoutes.wishlist),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person),
                    title: const Text('Profil'),
                    onTap: () => _go(context, AppRoutes.profile),
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings),
                    title: const Text('Pengaturan'),
                    onTap: () => _go(context, AppRoutes.settings),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Keluar'),
              onTap: () => confirmLogout(context),
            ),
          ],
        ),
      ),
    );
  }
}
