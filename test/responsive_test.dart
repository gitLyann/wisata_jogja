import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wisata_jogja/models/destination.dart';
import 'package:wisata_jogja/models/event_item.dart';
import 'package:wisata_jogja/models/weather.dart';
import 'package:wisata_jogja/utils/responsive.dart';
import 'package:wisata_jogja/widgets/destination_card.dart';
import 'package:wisata_jogja/widgets/destination_list_tile.dart';
import 'package:wisata_jogja/widgets/event_card.dart';
import 'package:wisata_jogja/widgets/weather_card.dart';

/// Ukuran layar (dp) yang mewakili berbagai jenis perangkat.
const devices = <String, Size>{
  'HP kecil (320x568)': Size(320, 568),
  'HP standar (360x800)': Size(360, 800),
  'HP besar (412x915)': Size(412, 915),
  'HP landscape (800x360)': Size(800, 360),
  'Tablet portrait (800x1280)': Size(800, 1280),
  'Tablet landscape (1280x800)': Size(1280, 800),
};

const _dest = Destination(
  id: '1',
  name: 'Candi Prambanan dengan nama yang cukup panjang sekali',
  category: 'Budaya',
  description: 'desk',
  address: 'Jl. Raya Solo - Yogyakarta No.16, Kranggan, Bokoharjo, Sleman',
  latitude: -7.75,
  longitude: 110.49,
  ticketPrice: 50000,
  rating: 4.7,
  reviewCount: 12,
);

final _weather = WeatherData(
  temperature: 29.4,
  feelsLike: 33.1,
  humidity: 78,
  windSpeed: 11,
  code: 61,
  daily: List.generate(
    7,
    (i) => DailyForecast(
      date: DateTime(2026, 12, 10 + i),
      code: 95,
      tempMax: 31,
      tempMin: 23,
      rainChance: 100,
    ),
  ),
);

final _event = EventItem(
  id: 'e1',
  title: 'Festival Kesenian Yogyakarta dengan judul yang cukup panjang',
  location: 'Taman Budaya Yogyakarta, Jl. Sriwedani No.1',
  startAt: DateTime(2026, 12, 20).millisecondsSinceEpoch,
  endAt: DateTime(2026, 12, 27).millisecondsSinceEpoch,
);

Future<void> _pump(WidgetTester tester, Size size, double textScale, Widget Function(BuildContext) body) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: Builder(builder: body)),
    ),
  ));
  await tester.pump();
}

void main() {
  test('Breakpoints mengikuti window size class Material 3', () {
    expect(Breakpoints.of(360), ScreenType.compact);
    expect(Breakpoints.of(599), ScreenType.compact);
    expect(Breakpoints.of(600), ScreenType.medium);
    expect(Breakpoints.of(839), ScreenType.medium);
    expect(Breakpoints.of(840), ScreenType.expanded);
  });

  test('GridMetrics: kolom bertambah seiring lebar layar', () {
    int cols(double w) => GridMetrics.compute(
          width: w, maxItemWidth: 200, spacing: 10, imageAspect: 0.72, footerHeight: 84,
        ).columns;
    expect(cols(296), 2); // HP kecil tetap 2 kolom
    expect(cols(388), 2);
    expect(cols(776), 4);
    expect(cols(1232), 6);
  });

  for (final scale in [1.0, 1.4]) {
    for (final entry in devices.entries) {
      testWidgets('Grid beranda tanpa overflow: ${entry.key}, font x$scale', (tester) async {
        await _pump(tester, entry.value, scale, (context) {
          final pad = context.pagePadding;
          return LayoutBuilder(builder: (context, box) {
            final m = GridMetrics.compute(
              width: box.maxWidth - pad * 2,
              maxItemWidth: context.responsive(compact: 200.0, medium: 220.0, expanded: 240.0),
              spacing: 10,
              imageAspect: 0.72,
              footerHeight: 84 * context.textScale,
            );
            return GridView.builder(
              padding: EdgeInsets.symmetric(horizontal: pad),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: m.columns,
                mainAxisExtent: m.itemExtent,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: 8,
              itemBuilder: (_, __) => DestinationCard(
                destination: _dest,
                isFavorite: false,
                onTap: () {},
                onFavorite: () {},
                distanceLabel: '12,3 km',
              ),
            );
          });
        });
        expect(tester.takeException(), isNull);
      });

      testWidgets('Daftar adaptif tanpa overflow: ${entry.key}, font x$scale', (tester) async {
        await _pump(tester, entry.value, scale, (context) {
          return AdaptiveColumnsList(
            padding: EdgeInsets.all(context.pagePadding),
            minItemWidth: 360,
            itemCount: 7,
            itemBuilder: (_, __) => DestinationListTile(
              destination: _dest,
              onTap: () {},
              distanceLabel: '12,3 km',
              trailing: IconButton(onPressed: () {}, icon: const Icon(Icons.bookmark_border)),
            ),
          );
        });
        expect(tester.takeException(), isNull);
        final tiles = find.byType(DestinationListTile);
        final xs = tiles.evaluate().map((e) => tester.getTopLeft(find.byWidget(e.widget).first).dx).toSet();
        // Layar >= ~760 dp memakai 2 kolom atau lebih, HP portrait 1 kolom.
        expect(xs.length > 1, entry.value.width >= 760, reason: 'jumlah kolom ${xs.length}');
      });

      testWidgets('Kartu cuaca & event tanpa overflow: ${entry.key}, font x$scale', (tester) async {
        await _pump(tester, entry.value, scale, (context) {
          return ListView(
            padding: EdgeInsets.all(context.pagePadding),
            children: [
              WeatherCard(data: _weather),
              EventCard(event: _event, isPast: false, onTap: () {}),
            ],
          );
        });
        expect(tester.takeException(), isNull);
      });

      testWidgets('Tinggi bottom sheet muat dengan keyboard: ${entry.key}', (tester) async {
        late double h;
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: entry.value,
              viewInsets: EdgeInsets.only(bottom: entry.value.height * 0.4), // keyboard
            ),
            child: Builder(builder: (context) {
              h = context.sheetHeight(0.7);
              return const SizedBox();
            }),
          ),
        ));
        expect(h + entry.value.height * 0.4, lessThanOrEqualTo(entry.value.height));
      });
    }
  }
}
