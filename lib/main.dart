import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/destination_provider.dart';
import 'providers/event_provider.dart';
import 'providers/itinerary_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/firebase_error_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    runApp(FirebaseErrorApp(error: e.toString()));
    return;
  }

  final settings = SettingsProvider();
  await settings.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<DestinationProvider>(create: (_) => DestinationProvider()),
        ChangeNotifierProvider<ItineraryProvider>(create: (_) => ItineraryProvider()),
        ChangeNotifierProvider<EventProvider>(create: (_) => EventProvider()),
      ],
      child: const WisataJogjaApp(),
    ),
  );
}
