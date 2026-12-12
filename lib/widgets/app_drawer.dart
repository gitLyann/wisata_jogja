import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_routes.dart';
import '../providers/auth_provider.dart';
import '../utils/dialogs.dart';

/// Satu item menu navigasi. Dipakai bersama oleh Drawer (HP) dan
/// NavigationRail (tablet / landscape) agar isinya selalu sama.
class AppNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// null = Beranda (halaman saat ini, tidak membuka rute baru).
  final String? route;

  const AppNavItem(this.icon, this.selectedIcon, this.label, this.route);
}

const List<AppNavItem> kNavItems = [
  AppNavItem(Icons.home_outlined, Icons.home, 'Beranda', null),
  AppNavItem(Icons.map_outlined, Icons.map, 'Peta Destinasi', AppRoutes.map),
  AppNavItem(Icons.wb_sunny_outlined, Icons.wb_sunny, 'Cuaca Destinasi', AppRoutes.weatherList),
  AppNavItem(Icons.event_outlined, Icons.event, 'Event & Budaya', AppRoutes.events),
  AppNavItem(Icons.route_outlined, Icons.route, 'Rencana Perjalanan', AppRoutes.itineraries),
  AppNavItem(Icons.bookmark_border, Icons.bookmark, 'Ingin Dikunjungi', AppRoutes.wishlist),
  AppNavItem(Icons.person_outline, Icons.person, 'Profil', AppRoutes.profile),
  AppNavItem(Icons.settings_outlined, Icons.settings, 'Pengaturan', AppRoutes.settings),
];

const AppNavItem kAdminNavItem =
    AppNavItem(Icons.insights_outlined, Icons.insights, 'Dashboard Admin', AppRoutes.adminDashboard);

/// Menu sesuai peran: admin mendapat menu Dashboard (sebelum Profil).
List<AppNavItem> navItemsFor(bool isAdmin) {
  if (!isAdmin) return kNavItems;
  final items = [...kNavItems];
  final profile = items.indexWhere((i) => i.route == AppRoutes.profile);
  items.insert(profile < 0 ? items.length : profile, kAdminNavItem);
  return items;
}

/// Navigasi samping (Drawer) dipakai di beranda pada layar HP (portrait).
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _go(BuildContext context, AppNavItem item) {
    Navigator.pop(context); // tutup drawer
    if (item.route != null) Navigator.pushNamed(context, item.route!);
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
                  for (final item in navItemsFor(auth.isAdmin))
                    ListTile(
                      leading: Icon(item.route == null ? item.selectedIcon : item.icon),
                      title: Text(item.label),
                      selected: item.route == null,
                      onTap: () => _go(context, item),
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

/// Navigasi samping permanen untuk layar lebar (tablet / HP landscape).
/// - Layar sangat lebar (>= 1200 dp): rail diperluas, label di samping ikon.
/// - Layar pendek (HP landscape): label disembunyikan, diganti tooltip,
///   dan rail bisa digulir agar tidak overflow.
class AppNavigationRail extends StatelessWidget {
  const AppNavigationRail({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = auth.displayName;
    final size = MediaQuery.sizeOf(context);
    final extended = size.width >= 1200;
    final short = size.height < 560;

    return NavigationRail(
      extended: extended,
      minExtendedWidth: 220,
      // Di layar pendek label disembunyikan agar item muat; nama menu tetap
      // muncul lewat tooltip saat ikon ditekan lama.
      labelType: (extended || short) ? NavigationRailLabelType.none : NavigationRailLabelType.all,
      selectedIndex: 0,
      groupAlignment: -1,
      scrollable: true, // bisa digulir bila tinggi layar tidak cukup
      trailingAtBottom: true,
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Tooltip(
          message: auth.isAdmin ? '$name (Admin)' : name,
          child: CircleAvatar(
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
          ),
        ),
      ),
      trailing: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: IconButton(
          tooltip: 'Keluar',
          icon: const Icon(Icons.logout),
          onPressed: () => confirmLogout(context),
        ),
      ),
      onDestinationSelected: (i) {
        final route = navItemsFor(auth.isAdmin)[i].route;
        if (route != null) Navigator.pushNamed(context, route);
      },
      destinations: [
        for (final item in navItemsFor(auth.isAdmin))
          NavigationRailDestination(
            icon: Tooltip(message: item.label, child: Icon(item.icon)),
            selectedIcon: Icon(item.selectedIcon),
            label: Text(item.label),
          ),
      ],
    );
  }
}
