// Fitur tambahan: cuaca di rencana perjalanan, bagikan, pengingat, dashboard admin.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wisata_jogja/models/admin_stats.dart';
import 'package:wisata_jogja/models/destination.dart';
import 'package:wisata_jogja/models/event_item.dart';
import 'package:wisata_jogja/models/itinerary.dart';
import 'package:wisata_jogja/models/weather.dart';
import 'package:wisata_jogja/models/wishlist_item.dart';
import 'package:wisata_jogja/providers/destination_provider.dart';
import 'package:wisata_jogja/services/weather_service.dart';
import 'package:wisata_jogja/utils/helpers.dart';
import 'package:wisata_jogja/utils/reminder_planner.dart';
import 'package:wisata_jogja/utils/share_text.dart';
import 'package:wisata_jogja/widgets/day_weather_tile.dart';

const _prambanan = Destination(
  id: 'p',
  name: 'Candi Prambanan',
  category: 'Budaya',
  description: 'Kompleks candi Hindu terbesar di Indonesia.',
  address: 'Sleman, DIY',
  latitude: -7.752,
  longitude: 110.491,
  ticketPrice: 50000,
  rating: 4.8,
  reviewCount: 10,
  imageUrl: 'https://example.com/p.jpg',
);
const _malioboro = Destination(
  id: 'm',
  name: 'Malioboro',
  category: 'Belanja',
  description: '',
  address: 'Kota Yogyakarta',
  latitude: -7.79,
  longitude: 110.365,
);
const _parangtritis = Destination(
  id: 't',
  name: 'Pantai Parangtritis',
  category: 'Pantai',
  description: '',
  address: 'Bantul',
  latitude: -8.02,
  longitude: 110.33,
  ticketPrice: 10000,
  rating: 4.2,
  reviewCount: 3,
);
final _byId = {for (final d in [_prambanan, _malioboro, _parangtritis]) d.id: d};

Map<String, dynamic> _dailyJson(String date, {int code = 61, int? rain = 80}) => {
      'daily': {
        'time': [date],
        'weather_code': [code],
        'temperature_2m_max': [30.4],
        'temperature_2m_min': [23.6],
        'precipitation_probability_max': [rain],
      },
    };

void main() {
  group('Cuaca di rencana perjalanan', () {
    test('fetchDaily mengirim start_date & end_date lalu parse JSON', () async {
      late Uri called;
      final service = WeatherService(client: MockClient((req) async {
        called = req.url;
        return http.Response(jsonEncode(_dailyJson('2026-12-12')), 200);
      }));
      final list = await service.fetchDaily(-7.75, 110.49, start: DateTime(2026, 12, 12));
      expect(called.queryParameters['start_date'], '2026-12-12');
      expect(called.queryParameters['end_date'], '2026-12-12');
      expect(called.queryParameters.containsKey('current'), isFalse);
      expect(list.single.code, 61);
      expect(list.single.rainChance, 80);
    });

    test('inForecastRange: hari ini s/d H+15', () {
      final now = DateTime(2026, 12, 10, 21);
      expect(WeatherService.inForecastRange(DateTime(2026, 12, 10), now: now), isTrue);
      expect(WeatherService.inForecastRange(DateTime(2026, 12, 25), now: now), isTrue);
      expect(WeatherService.inForecastRange(DateTime(2026, 12, 26), now: now), isFalse);
      expect(WeatherService.inForecastRange(DateTime(2026, 12, 9), now: now), isFalse);
    });

    test('listFromJson melewati hari yang datanya null', () {
      final list = DailyForecast.listFromJson({
        'time': ['2026-12-10', '2026-12-11'],
        'weather_code': [null, 2],
        'temperature_2m_max': [30, 31],
        'temperature_2m_min': [22, 23],
      });
      expect(list, hasLength(1));
      expect(list.single.date, DateTime(2026, 12, 11));
    });

    test('dayWeatherAdvice', () {
      DailyForecast f(int code, int? rain, [double max = 30]) => DailyForecast(
          date: DateTime(2026), code: code, tempMax: max, tempMin: 22, rainChance: rain);
      expect(dayWeatherAdvice(f(95, 50)), contains('dalam ruangan'));
      expect(dayWeatherAdvice(f(2, 70)), contains('payung'));
      expect(dayWeatherAdvice(f(2, 40)), contains('payung lipat'));
      expect(dayWeatherAdvice(f(1, 10, 34)), contains('panas'));
      expect(dayWeatherAdvice(f(1, 10)), contains('mendukung'));
    });

    testWidgets('DayWeatherTile menampilkan prakiraan dari API', (tester) async {
      final today = DateTime.now();
      final ymd = '${today.year}-${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}';
      final service = WeatherService(
        client: MockClient((_) async => http.Response(jsonEncode(_dailyJson(ymd)), 200)),
      );
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DayWeatherTile(
            latitude: -7.75,
            longitude: 110.49,
            date: today,
            placeName: 'Candi Prambanan',
            service: service,
          ),
        ),
      ));
      expect(find.text('Memuat prakiraan cuaca...'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.textContaining('Hujan ringan'), findsOneWidget);
      expect(find.textContaining('hujan 80%'), findsOneWidget);
      expect(find.text('Sekitar Candi Prambanan'), findsOneWidget);
    });

    testWidgets('DayWeatherTile: tanggal terlalu jauh tidak memanggil API', (tester) async {
      var calls = 0;
      final service = WeatherService(client: MockClient((_) async {
        calls++;
        return http.Response('{}', 200);
      }));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DayWeatherTile(
            latitude: 0,
            longitude: 0,
            date: DateTime.now().add(const Duration(days: 40)),
            placeName: 'X',
            service: service,
          ),
        ),
      ));
      await tester.pump();
      expect(calls, 0);
      expect(find.textContaining('16 hari'), findsOneWidget);
    });
  });

  group('Bagikan', () {
    test('teks destinasi berisi nama, rating, harga, tautan peta', () {
      final t = destinationShareText(_prambanan);
      expect(t, contains('Candi Prambanan (Budaya)'));
      expect(t, contains('4.8 dari 10 ulasan'));
      expect(t, contains('Rp 50.000'));
      expect(t, contains('https://www.google.com/maps/search/?api=1&query=-7.752%2C110.491'));
    });

    test('deskripsi panjang dipotong', () {
      final long = Destination(
        id: 'x',
        name: 'X',
        category: 'Alam',
        description: 'a' * 300,
        address: '',
        latitude: 0,
        longitude: 0,
      );
      expect(destinationShareText(long), contains('...'));
      expect(destinationShareText(long).contains('a' * 200), isFalse);
    });

    test('teks rencana per hari + total biaya', () {
      final it = Itinerary(
        id: 'i',
        title: 'Liburan Jogja',
        days: 2,
        startDate: DateTime(2026, 12, 20).millisecondsSinceEpoch,
        plan: const {
          1: ['p', 'm'],
          2: ['t', 'hilang'],
        },
      );
      final t = itineraryShareText(it, (id) => _byId[id]);
      expect(t, contains('Liburan Jogja (2 hari)'));
      expect(t, contains('Hari 1:\n  1. Candi Prambanan - Rp 50.000\n  2. Malioboro - Gratis'));
      expect(t, contains('Hari 2:\n  1. Pantai Parangtritis'));
      expect(t, isNot(contains('hilang')));
      expect(t, contains('Rp 60.000 per orang'));
    });
  });

  group('Pengingat', () {
    final now = DateTime(2026, 12, 10, 12);

    test('stableId selalu sama & positif', () {
      expect(stableId('wish:p:day'), stableId('wish:p:day'));
      expect(stableId('wish:p:day'), isNot(stableId('wish:p:eve')));
      expect(stableId('apa saja'), greaterThanOrEqualTo(0));
    });

    test('wishlist: H-1 19.00 & hari-H 07.00, abaikan yang dikunjungi/tanpa tanggal', () {
      final entries = [
        WishlistEntry(
          destination: _prambanan,
          item: WishlistItem(
            destinationId: 'p',
            plannedAt: DateTime(2026, 12, 15).millisecondsSinceEpoch,
            note: 'Bawa kamera',
          ),
        ),
        WishlistEntry(
          destination: _malioboro,
          item: WishlistItem(
            destinationId: 'm',
            visited: true,
            plannedAt: DateTime(2026, 12, 15).millisecondsSinceEpoch,
          ),
        ),
        const WishlistEntry(
          destination: _parangtritis,
          item: WishlistItem(destinationId: 't'),
        ),
      ];
      final r = wishlistReminders(entries, now: now);
      expect(r, hasLength(2));
      expect(r[0].at, DateTime(2026, 12, 14, 19));
      expect(r[0].body, contains('Bawa kamera'));
      expect(r[1].at, DateTime(2026, 12, 15, 7));
      expect(r[1].title, 'Hari ini: kunjungi Candi Prambanan');
      expect(r.every((x) => x.payload.startsWith('$kWishlistGroup:')), isTrue);
    });

    test('jadwal yang sudah lewat tidak dibuat', () {
      final entries = [
        WishlistEntry(
          destination: _prambanan,
          item: WishlistItem(
            destinationId: 'p',
            plannedAt: DateTime(2026, 12, 10).millisecondsSinceEpoch,
          ),
        ),
      ];
      // Sekarang 10 Des 12.00: H-1 (9 Des) & 07.00 hari ini sudah lewat.
      expect(wishlistReminders(entries, now: now), isEmpty);
    });

    test('rencana perjalanan: H-1 + tiap hari berisi nama destinasi', () {
      final it = Itinerary(
        id: 'i',
        title: 'Liburan',
        days: 3,
        startDate: DateTime(2026, 12, 20).millisecondsSinceEpoch,
        plan: const {
          1: ['p'],
          2: <String>[],
          3: ['m', 't'],
        },
      );
      final r = itineraryReminders([it], (id) => _byId[id], now: now);
      expect(r.map((x) => x.at), [
        DateTime(2026, 12, 19, 19),
        DateTime(2026, 12, 20, 7),
        DateTime(2026, 12, 22, 7), // hari 2 kosong dilewati
      ]);
      expect(r.last.body, 'Tujuan hari ini: Malioboro, Pantai Parangtritis');
    });

    test('rencana tanpa tanggal mulai tidak dijadwalkan', () {
      const it = Itinerary(id: 'i', title: 'X', plan: {
        1: ['p']
      });
      expect(itineraryReminders([it], (id) => _byId[id], now: now), isEmpty);
    });
  });

  group('Statistik admin', () {
    final now = DateTime(2026, 12, 10);
    final events = [
      EventItem(id: 'e1', title: 'Lama', startAt: DateTime(2026, 11, 1).millisecondsSinceEpoch),
      EventItem(id: 'e2', title: 'Nanti', startAt: DateTime(2026, 12, 24).millisecondsSinceEpoch),
    ];
    final users = [
      UserSummary(
        uid: 'a',
        name: 'Admin',
        email: 'a@x.com',
        role: 'admin',
        createdAt: DateTime(2026, 1, 1).millisecondsSinceEpoch,
      ),
      UserSummary(
        uid: 'b',
        name: 'Budi',
        email: 'b@x.com',
        createdAt: DateTime(2026, 12, 8).millisecondsSinceEpoch,
        wishlist: const {
          'p': WishlistItem(destinationId: 'p', visited: true),
          'm': WishlistItem(destinationId: 'm'),
          'hapus': WishlistItem(destinationId: 'hapus'),
        },
      ),
      UserSummary(
        uid: 'c',
        name: 'Citra',
        email: 'c@x.com',
        createdAt: DateTime(2026, 12, 9).millisecondsSinceEpoch,
        wishlist: const {'p': WishlistItem(destinationId: 'p')},
      ),
    ];

    test('ringkasan destinasi, ulasan, harga, kategori, event', () {
      final s = AdminStats.compute(
        destinations: [_prambanan, _malioboro, _parangtritis],
        events: events,
        categories: kCategories,
        now: now,
      );
      expect(s.destinationCount, 3);
      expect(s.totalReviews, 13);
      expect(s.averageRating, closeTo(4.5, 0.001));
      expect(s.unreviewedCount, 1);
      expect(s.freeCount, 1);
      expect(s.averagePaidPrice, 30000);
      expect(s.perCategory['Budaya'], 1);
      expect(s.perCategory['Alam'], 0); // kategori kosong tetap tampil
      expect(s.topRated.first.id, 'p');
      expect(s.needsAttention.map((d) => d.id), ['m', 't']);
      expect(s.upcomingEventCount, 1);
      expect(s.userCount, isNull); // data pengguna belum ada
    });

    test('statistik pengguna & wishlist', () {
      final s = AdminStats.compute(
        destinations: [_prambanan, _malioboro, _parangtritis],
        events: events,
        categories: kCategories,
        users: users,
        now: now,
      );
      expect(s.userCount, 3);
      expect(s.adminCount, 1);
      expect(s.newUsersLast7Days, 2);
      expect(s.mostWishlisted.first.destination.id, 'p');
      expect(s.mostWishlisted.first.count, 2);
      expect(s.mostWishlisted.map((r) => r.destination.id), isNot(contains('hapus')));
      expect(s.mostVisited.single.count, 1);
      expect(s.newestUsers.first.name, 'Citra');
    });

    test('UserSummary.fromMap membaca wishlist format baru & lama', () {
      final u = UserSummary.fromMap({
        'name': 'Dewi',
        'wishlistItems': {
          'p': {'visited': true}
        },
        'wishlist': ['m'],
      }, uid: 'd');
      expect(u.wishlist.keys, containsAll(['p', 'm']));
      expect(u.wishlist['p']!.visited, isTrue);
    });
  });
}
