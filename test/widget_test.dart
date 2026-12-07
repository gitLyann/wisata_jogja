import 'package:flutter_test/flutter_test.dart';
import 'package:wisata_jogja/models/destination.dart';
import 'package:wisata_jogja/utils/helpers.dart';

void main() {
  test('formatRupiah', () {
    expect(formatRupiah(0), 'Gratis');
    expect(formatRupiah(50000), 'Rp 50.000');
    expect(formatRupiah(1250000), 'Rp 1.250.000');
  });

  test('validator email & password', () {
    expect(validateEmail('a@b.com'), isNull);
    expect(validateEmail('salah'), isNotNull);
    expect(validatePassword('123'), isNotNull);
    expect(validatePassword('123456'), isNull);
  });

  test('Destination toMap <-> fromJson', () {
    const d = Destination(
      id: 'x',
      name: 'Tes',
      category: 'Alam',
      description: 'desk',
      address: 'alamat',
      latitude: -7.8,
      longitude: 110.3,
      ticketPrice: 10000,
    );
    final back = Destination.fromJson(d.toMap());
    expect(back.name, 'Tes');
    expect(back.latitude, -7.8);
    expect(back.ticketPrice, 10000);
  });
}
