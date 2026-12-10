import 'package:flutter_test/flutter_test.dart';
import 'package:wisata_jogja/models/destination.dart';
import 'package:wisata_jogja/models/weather.dart';
import 'package:wisata_jogja/models/wishlist_item.dart';
import 'package:wisata_jogja/providers/destination_provider.dart';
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

  test('PriceFilter matches', () {
    expect(PriceFilter.free.matches(0), isTrue);
    expect(PriceFilter.free.matches(5000), isFalse);
    expect(PriceFilter.upTo15k.matches(10000), isTrue);
    expect(PriceFilter.from15kTo50k.matches(50000), isTrue);
    expect(PriceFilter.above50k.matches(50001), isTrue);
  });

  test('WishlistItem copyWith', () {
    const w = WishlistItem(destinationId: 'a', addedAt: 1);
    final v = w.copyWith(visited: true, note: 'catatan');
    expect(v.visited, isTrue);
    expect(v.note, 'catatan');
    expect(v.addedAt, 1);
  });

  test('weatherAdvice', () {
    const rainy = WeatherData(
      temperature: 27,
      feelsLike: 29,
      humidity: 80,
      windSpeed: 5,
      code: 63,
      daily: [],
    );
    expect(weatherAdvice(rainy).contains('payung'), isTrue);
    const sunny = WeatherData(
      temperature: 28,
      feelsLike: 30,
      humidity: 60,
      windSpeed: 5,
      code: 0,
      daily: [],
    );
    expect(weatherAdvice(sunny).contains('cerah'), isTrue);
  });
}
