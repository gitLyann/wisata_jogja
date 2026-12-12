// Job 7: Form & Validasi.
// Unit test fungsi validator + widget test form registrasi.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wisata_jogja/providers/auth_provider.dart';
import 'package:wisata_jogja/screens/register_screen.dart';
import 'package:wisata_jogja/utils/helpers.dart';

/// AuthProvider palsu agar form bisa dites tanpa Firebase.
class _FakeAuth extends ChangeNotifier implements AuthProvider {
  @override
  bool get loading => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Validator', () {
    test('validateName', () {
      expect(validateName(''), 'Nama wajib diisi');
      expect(validateName('Al'), isNotNull);
      expect(validateName('Budi 123'), isNotNull);
      expect(validateName("La D'Raz"), isNull);
    });

    test('validatePhone', () {
      expect(validatePhone(''), isNotNull);
      expect(validatePhone('', required: false), isNull);
      expect(validatePhone('08123'), isNotNull); // terlalu pendek
      expect(validatePhone('08123abc456'), isNotNull); // bukan angka
      expect(validatePhone('0812345678901234'), isNotNull); // > 15 digit
      expect(validatePhone('081234567890'), isNull);
      expect(validatePhone('0812-3456-789'), isNull); // strip diabaikan
    });

    test('validateConfirmPassword', () {
      expect(validateConfirmPassword('', 'rahasia'), isNotNull);
      expect(validateConfirmPassword('rahasib', 'rahasia'), 'Kata sandi tidak sama');
      expect(validateConfirmPassword('rahasia', 'rahasia'), isNull);
    });

    test('validateTicketPrice', () {
      expect(validateTicketPrice(''), isNotNull);
      expect(validateTicketPrice('-5'), 'Harga tidak boleh negatif');
      expect(validateTicketPrice('15.000'), isNotNull);
      expect(validateTicketPrice('999999999'), isNotNull);
      expect(validateTicketPrice('0'), isNull);
      expect(validateTicketPrice('25000'), isNull);
    });

    test('validateImageUrl', () {
      expect(validateImageUrl(''), isNull); // opsional
      expect(validateImageUrl('http://a.com/x.jpg'), isNotNull);
      expect(validateImageUrl('https://'), isNotNull);
      expect(validateImageUrl('https://upload.wikimedia.org/a.jpg'), isNull);
    });

    test('validateMinLength', () {
      expect(validateMinLength('  ', 'Deskripsi', 20), 'Deskripsi wajib diisi');
      expect(validateMinLength('pendek', 'Deskripsi', 20), contains('minimal 20'));
      expect(validateMinLength('a' * 20, 'Deskripsi', 20), isNull);
    });
  });

  group('Form registrasi', () {
    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _FakeAuth(),
          child: const MaterialApp(home: RegisterScreen()),
        ),
      );
    }

    Future<void> tapDaftar(WidgetTester tester) async {
      final btn = find.widgetWithText(FilledButton, 'Daftar');
      await tester.ensureVisible(btn);
      await tester.tap(btn);
      // Tunggu animasi pesan error & SnackBar selesai.
      await tester.pumpAndSettle();
    }

    testWidgets('kosong -> pesan error tampil & tidak ada dialog', (tester) async {
      await pump(tester);
      await tapDaftar(tester);
      expect(find.text('Nama tidak boleh kosong'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Nomor telepon tidak boleh kosong'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
      expect(find.text('Tanggal lahir wajib dipilih'), findsWidgets);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('konfirmasi sandi berbeda -> pesan error', (tester) async {
      await pump(tester);
      final pass = find.byType(TextFormField);
      await tester.enterText(pass.at(3), 'rahasia123');
      await tester.enterText(pass.at(4), 'rahasia999');
      await tapDaftar(tester);
      expect(find.text('Konfirmasi kata sandi tidak sesuai'), findsOneWidget);
    });
  });
}
