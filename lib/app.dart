import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_routes.dart';
import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/change_password_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/event_form_screen.dart';
import 'screens/events_screen.dart';
import 'screens/itinerary_editor_screen.dart';
import 'screens/itinerary_list_screen.dart';
import 'screens/map_screen.dart';
import 'screens/form_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/weather_detail_screen.dart';
import 'screens/weather_list_screen.dart';
import 'screens/wishlist_screen.dart';
import 'widgets/reminder_sync.dart';

class WisataJogjaApp extends StatelessWidget {
  const WisataJogjaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      title: 'WisataJogja',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: settings.themeMode,
      // Ukuran font sistem tetap dihormati, tapi dibatasi agar layout tidak
      // rusak pada HP yang memakai pengaturan font sangat besar.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: 0.85,
        maxScaleFactor: 1.4,
        child: child!,
      ),
      initialRoute: AppRoutes.root,
      routes: {
        AppRoutes.root: (_) => const AuthGate(),
        AppRoutes.register: (_) => const RegisterScreen(),
        AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
        AppRoutes.changePassword: (_) => const ChangePasswordScreen(),
        AppRoutes.detail: (_) => const DetailScreen(),
        AppRoutes.wishlist: (_) => const WishlistScreen(),
        AppRoutes.form: (_) => const FormScreen(),
        AppRoutes.profile: (_) => const ProfileScreen(),
        AppRoutes.settings: (_) => const SettingsScreen(),
        AppRoutes.map: (_) => const MapScreen(),
        AppRoutes.weatherList: (_) => const WeatherListScreen(),
        AppRoutes.weatherDetail: (_) => const WeatherDetailScreen(),
        AppRoutes.itineraries: (_) => const ItineraryListScreen(),
        AppRoutes.itineraryEdit: (_) => const ItineraryEditorScreen(),
        AppRoutes.events: (_) => const EventsScreen(),
        AppRoutes.eventForm: (_) => const EventFormScreen(),
        AppRoutes.adminDashboard: (_) => const AdminDashboardScreen(),
      },
    );
  }
}

/// Menentukan halaman awal berdasarkan status login Firebase.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.initialized) return const SplashScreen();
    if (auth.user == null) return const LoginScreen();
    return const ReminderSync(child: HomeScreen());
  }
}
