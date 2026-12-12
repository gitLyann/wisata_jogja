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
      expect(validatePhone('0812-3456-789'), isNotNull); // bukan angka saja
      expect(validatePhone('1234567890'), isNotNull); // awalan salah
      expect(validatePhone('081234567890'), isNull);
      expect(validatePhone('6281234567890'), isNull);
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
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _FakeAuth(),
          child: const MaterialApp(home: RegisterScreen()),
        ),
      );
    }

    testWidgets('kosong -> semua pesan error tampil', (tester) async {
      await pump(tester);
      await tester.ensureVisible(find.text('Daftar').last);
      await tester.tap(find.text('Daftar').last);
      await tester.pump();

      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Nomor telepon wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
      expect(find.text('Anda harus menyetujui syarat & ketentuan'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('isian valid -> dialog konfirmasi muncul', (tester) async {
      await pump(tester);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Mulisa');
      await tester.enterText(fields.at(1), 'mulisa@example.com');
      await tester.enterText(fields.at(2), '081234567890');
      await tester.enterText(fields.at(3), 'rahasia1');
      await tester.enterText(fields.at(4), 'rahasia1');
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();

      await tester.ensureVisible(find.text('Daftar').last);
      await tester.tap(find.text('Daftar').last);
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi pendaftaran'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.textContaining('No. telepon: 081234567890'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('nomor telepon hanya menerima angka', (tester) async {
      await pump(tester);
      final phone = find.byType(TextFormField).at(2);
      await tester.enterText(phone, '08ab12-34');
      expect(find.text('081234'), findsOneWidget);
    });
  });
}
