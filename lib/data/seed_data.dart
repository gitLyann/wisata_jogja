import '../models/destination.dart';
import '../models/event_item.dart';

/// Data contoh destinasi Yogyakarta (harga tiket hanya perkiraan).
/// ID tetap, sehingga menekan "Isi data contoh" berulang kali tidak menggandakan data.
class SeedData {
  SeedData._();

  static List<Destination> build(String uid) {
    final now = DateTime.now().millisecondsSinceEpoch;
    Destination d(String id, String name, String cat, String desc, String addr,
            double lat, double lon, int price) =>
        Destination(
          id: 'seed_$id',
          name: name,
          category: cat,
          description: desc,
          address: addr,
          latitude: lat,
          longitude: lon,
          ticketPrice: price,
          createdBy: uid,
          createdAt: now,
        );

    return [
      d('prambanan', 'Candi Prambanan', 'Budaya',
          'Kompleks candi Hindu terbesar di Indonesia yang dibangun pada abad ke-9 dan menjadi Warisan Dunia UNESCO. Cocok dikunjungi saat sore untuk melihat siluet candi.',
          'Jl. Raya Solo - Yogyakarta, Prambanan, Sleman', -7.7520, 110.4915, 50000),
      d('keraton', 'Keraton Yogyakarta', 'Budaya',
          'Istana resmi Kesultanan Ngayogyakarta Hadiningrat. Pengunjung dapat melihat museum, arsitektur Jawa, dan pertunjukan budaya.',
          'Jl. Rotowijayan Blok No. 1, Panembahan, Kraton', -7.8053, 110.3642, 15000),
      d('tamansari', 'Taman Sari', 'Budaya',
          'Bekas taman istirahat keluarga kerajaan dengan kolam pemandian, lorong bawah tanah, dan Sumur Gumuling yang ikonik.',
          'Patehan, Kraton, Kota Yogyakarta', -7.8100, 110.3594, 15000),
      d('malioboro', 'Jalan Malioboro', 'Belanja',
          'Jantung wisata kota Yogyakarta: pusat oleh-oleh, batik, jajanan, dan andong. Ramai dan hidup hingga malam hari.',
          'Jl. Malioboro, Sosromenduran, Gedong Tengen', -7.7926, 110.3658, 0),
      d('parangtritis', 'Pantai Parangtritis', 'Pantai',
          'Pantai legendaris dengan ombak besar dan gumuk pasir. Populer untuk menikmati matahari terbenam dan naik delman.',
          'Parangtritis, Kretek, Bantul', -8.0250, 110.3292, 10000),
      d('indrayanti', 'Pantai Indrayanti', 'Pantai',
          'Pantai berpasir putih dengan air jernih dan deretan kafe tepi pantai di Gunungkidul.',
          'Tepus, Gunungkidul', -8.1507, 110.6125, 10000),
      d('mangunan', 'Hutan Pinus Mangunan', 'Alam',
          'Hutan pinus sejuk dengan spot foto, kabut pagi, dan pemandangan Sungai Oyo dari ketinggian.',
          'Mangunan, Dlingo, Bantul', -7.9269, 110.4290, 10000),
      d('breksi', 'Tebing Breksi', 'Alam',
          'Bekas tambang batu yang disulap menjadi taman wisata dengan ukiran tebing dan panggung seni.',
          'Sambirejo, Prambanan, Sleman', -7.7826, 110.5072, 10000),
      d('gudeg', 'Gudeg Wijilan', 'Kuliner',
          'Sentra gudeg khas Yogyakarta dengan cita rasa manis, lengkap dengan krecek dan ayam kampung.',
          'Jl. Wijilan, Panembahan, Kraton', -7.8050, 110.3650, 0),
    ];
  }
}

/// Data contoh event (tanggal dihitung dari hari ini; isi hanya contoh).
class SeedEvents {
  SeedEvents._();

  static List<EventItem> build(String uid) {
    final now = DateTime.now();
    int day(int offset) =>
        DateTime(now.year, now.month, now.day + offset).millisecondsSinceEpoch;
    EventItem e(String id, String title, String loc, String desc, int start, int end) =>
        EventItem(
          id: 'seed_$id',
          title: title,
          location: loc,
          description: desc,
          startAt: start,
          endAt: end,
          createdBy: uid,
          createdAt: now.millisecondsSinceEpoch,
        );

    return [
      e('wayang', 'Pentas Wayang Kulit (contoh)', 'Keraton Yogyakarta',
          'Data contoh. Pertunjukan wayang kulit dengan dalang dan gamelan.', day(7), 0),
      e('batik', 'Pameran Batik dan Kerajinan (contoh)', 'Kawasan Malioboro',
          'Data contoh. Pameran batik, tenun, dan kerajinan perak dari pengrajin lokal.',
          day(14), day(17)),
      e('gamelan', 'Festival Gamelan (contoh)', 'Taman Budaya Yogyakarta',
          'Data contoh. Penampilan komunitas gamelan dari berbagai daerah.', day(30), day(31)),
      e('pasar', 'Pasar Malam Rakyat (contoh)', 'Alun-alun Yogyakarta',
          'Data contoh event yang sudah lewat.', day(-10), day(-8)),
    ];
  }
}
