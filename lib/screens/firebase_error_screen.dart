import 'package:flutter/material.dart';
import '../config/app_theme.dart';

/// Tampil bila Firebase belum dikonfigurasi (belum menjalankan flutterfire configure).
class FirebaseErrorApp extends StatelessWidget {
  final String error;
  const FirebaseErrorApp({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        appBar: AppBar(title: const Text('Setup Firebase diperlukan')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Firebase belum terkonfigurasi. Jalankan perintah berikut di folder proyek:'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                color: Colors.black12,
                child: const SelectableText(
                  'dart pub global activate flutterfire_cli\nflutterfire configure\nflutter run',
                  style: TextStyle(fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Detail lengkap ada di README.md.'),
              const SizedBox(height: 16),
              Text('Pesan error:\n$error', style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
