# WisataJogja

Panduan destinasi wisata di Yogyakarta. Proyek Akhir **TIN6145 - Pengembangan Aplikasi Mobile** (Flutter + Dart, Android).

**Kelompok 1**
- La D'Raz Ar Rauf Mamora
- Mulisa Kusuma Wardani
- Mohamad Rizka Sholihin

> Kerja kelompok lewat GitHub? Lihat **PANDUAN_TIM.md** (Firebase bersama, alur Git, pembagian tugas, daftar periksa).

## Fitur
- Registrasi, login, logout (Firebase Authentication) + profil di Cloud Firestore
- Daftar destinasi dalam **grid** (atau daftar), pencarian, filter kategori
- Detail destinasi, **ulasan & rating pengguna** (Firestore, realtime)
- **Cuaca lokasi wisata** dari REST API Open-Meteo (cuaca saat ini + prakiraan 3 hari dengan keterangan teks & peluang hujan; loading, error, timeout, HTTPS)
- **Cari lokasi berdasarkan nama tempat** (REST API Nominatim/OpenStreetMap), koordinat terisi otomatis
- **Urutkan** (nama, rating tertinggi, harga termurah) dan **filter harga** (gratis / rentang harga)
- **Lupa kata sandi** (tautan reset lewat email dari Firebase) dan **Ubah kata sandi** di Profil
- **Role admin / user** (admin mengelola destinasi & event; user melihat, mengulas, wishlist)
- **Destinasi terdekat** otomatis dari GPS (geolocator, rumus Haversine) dan **peta interaktif** OpenStreetMap (flutter_map)
- **Rencana perjalanan 1-3 hari** (susun & urutkan destinasi per hari, perkiraan biaya tiket)
- **Prakiraan cuaca per hari di rencana perjalanan** (Open-Meteo `start_date`/`end_date`, hingga 16 hari ke depan) beserta saran (bawa payung, pilih destinasi dalam ruangan saat badai)
- **Notifikasi pengingat** (flutter_local_notifications): H-1 pukul 19.00 dan hari-H pukul 07.00 untuk tanggal rencana di wishlist & rencana perjalanan; bisa diaktifkan/dimatikan di Pengaturan, ada tombol notifikasi uji
- **Bagikan** destinasi & rencana perjalanan ke WhatsApp/aplikasi lain (share_plus), lengkap dengan tautan Google Maps
- **Dashboard admin**: jumlah destinasi/pengguna/ulasan/event, grafik destinasi per kategori, rating tertinggi, paling banyak diulas, paling diminati (wishlist), pengguna terbaru, dan destinasi yang perlu dilengkapi
- **Event & Budaya** (koleksi Firestore, dikelola admin)
- Tombol **Buka di Google Maps** di halaman detail
- **Saran dari cuaca** (mis. bawa payung bila peluang hujan tinggi)
- Daftar **"Ingin dikunjungi"** (wishlist) dengan tanda **sudah dikunjungi**, **catatan pribadi**, dan **tanggal rencana**
- CRUD destinasi (tambah, lihat, ubah, hapus) di Firestore + **cache lokal SQLite**
- Tema terang/gelap/sistem & mode tampilan (SharedPreferences)
- Layout responsif (jumlah kolom menyesuaikan lebar layar, mendukung text scale besar)

## Cara menjalankan

Prasyarat: Flutter stable terpasang, Android emulator/perangkat, akun Google (untuk Firebase), Node.js (untuk Firebase CLI).

### 1. Siapkan folder platform Android (sekali saja)
Folder `android/` dibuat oleh Flutter, jalankan di folder proyek ini:
```bash
flutter create --platforms=android --project-name wisata_jogja --org com.kelompok1 .
```
(Perintah ini tidak menimpa file `lib/` maupun `pubspec.yaml` yang sudah ada.)

### 2. Buat proyek Firebase
1. Buka https://console.firebase.google.com -> **Add project**.
2. **Build -> Authentication -> Get started -> Sign-in method -> Email/Password -> Enable**.
3. **Build -> Firestore Database -> Create database** (mode produksi atau test).
4. Tab **Rules**, tempel lalu **Publish**:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
    match /destinations/{doc=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 3. Hubungkan aplikasi ke Firebase
```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```
Pilih proyek Firebase tadi dan platform **android**. Perintah ini menimpa `lib/firebase_options.dart` dan membuat `android/app/google-services.json` (konfigurasi klien, boleh ikut dikumpulkan).

### 4. Jalankan
```bash
flutter pub get
flutter run
```
Saat pertama dibuka: daftar akun baru -> di beranda tekan **"Isi data contoh"** untuk mengisi 9 destinasi Yogyakarta.

### Troubleshooting
- Error `minSdkVersion` saat build: buka `android/app/build.gradle(.kts)` dan set `minSdk = 23` (atau `minSdkVersion 23`).
- Layar "Setup Firebase diperlukan" muncul: langkah 3 belum dijalankan.
- Cuaca/gambar tidak muncul: pastikan emulator punya internet. Untuk build **release** tambahkan `<uses-permission android:name="android.permission.INTERNET"/>` di `android/app/src/main/AndroidManifest.xml` (build debug sudah otomatis).
- Pengujian unit: `flutter test`

## Lupa & ubah kata sandi
- **Lupa kata sandi** (halaman login): pengguna mengisi email, Firebase Authentication mengirim email berisi tautan reset. Pengguna membuat sandi baru lewat halaman web Firebase, lalu masuk lagi. Sandi lama tidak diperlukan.
- **Ubah kata sandi** (Profil): untuk pengguna yang sudah login, wajib memasukkan sandi lama (re-autentikasi). Tersedia tombol "Lupa sandi lama? Kirim tautan reset" yang memakai alur yang sama.
- Keamanan: sandi tidak pernah dikirim, ditampilkan, atau disimpan di aplikasi/Firestore (Firebase hanya menyimpan hash). Pesan hasil reset dibuat netral agar email terdaftar tidak bisa ditebak, dan tombol kirim dikunci 60 detik.
- Pengaturan: Firebase Console -> Authentication -> Templates -> Password reset (bahasa & nama pengirim). Email bisa masuk folder Spam.

## Role admin
- Setiap akun baru otomatis berperan `user`. Admin ditentukan **manual** lewat Firebase Console:
  Firestore Database -> koleksi `users` -> dokumen akun yang dipilih -> **Add field** `role` (string) = `admin`.
- Role tidak bisa diubah dari aplikasi (dijaga oleh `firestore.rules`).
- Admin: tambah/ubah/hapus destinasi, isi data contoh, kelola event, hapus ulasan siapa pun, dan membuka **Dashboard Admin** (menu samping).
- User: lihat destinasi, cuaca, peta, wishlist, rencana perjalanan, tulis & hapus ulasan sendiri.

## Notifikasi pengingat (Android)
- Aktifkan di **Pengaturan -> Pengingat perjalanan** (Android 13+ akan meminta izin notifikasi).
- Tekan **Kirim notifikasi uji** untuk memastikan notifikasi muncul.
- Jadwal dibuat otomatis dari tanggal rencana di "Ingin dikunjungi" dan tanggal mulai Rencana Perjalanan, dan diperbarui setiap data berubah. Semua pengingat dihapus saat keluar akun.
- Memakai mode *inexact* (tanpa izin alarm tepat waktu), sehingga notifikasi bisa bergeser beberapa menit. Konfigurasi Android (izin, receiver, desugaring) sudah ada di `android/app/src/main/AndroidManifest.xml` dan `android/app/build.gradle.kts`.

## Izin lokasi (Android)
Tambahkan di `android/app/src/main/AndroidManifest.xml`, di dalam `<manifest>` sebelum `<application>`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
```
Di emulator, atur lokasi lewat **... (Extended controls) -> Location**.

## Akun uji
Aplikasi memakai Firebase milik masing-masing penguji, jadi akun dibuat sendiri lewat layar **Daftar**.
Contoh: `penguji@example.com` / `123456` (daftar dulu).

## Konfigurasi REST API & kunci
- API: **Open-Meteo** (https://open-meteo.com/en/docs), endpoint `https://api.open-meteo.com/v1/forecast`.
- API kedua (pencarian lokasi): **Nominatim OpenStreetMap** (https://nominatim.org/release-docs/latest/api/Search/), endpoint `https://nominatim.openstreetmap.org/search`, tanpa API key, memakai header User-Agent sesuai kebijakan penggunaan.
- Semua konfigurasi API ada di **satu file**: `lib/config/api_config.dart`.
- Open-Meteo **tidak memerlukan API key**; bila memakai API berkunci, isi `ApiConfig.weatherApiKey` di file tersebut. Tidak ada kunci rahasia pribadi di repositori ini.

## Struktur folder `lib/`
```
lib/
  main.dart, app.dart        # entry point, MaterialApp, named routes, AuthGate
  firebase_options.dart      # dibuat flutterfire configure
  config/                    # api_config, app_routes, app_theme
  models/                    # Destination, Review, AppUser, WeatherData
  services/                  # auth, firestore, local_db (sqflite), weather (http), prefs
  providers/                 # AuthProvider, DestinationProvider, SettingsProvider
  screens/                   # 10 layar
  widgets/                   # custom widget reusable
  utils/                     # helpers (fungsi bantu), dialogs
  data/                      # seed_data
```

## Pemetaan modul ke file dan layar

| Modul | Bukti di aplikasi | File | Layar |
|---|---|---|---|
| Job 1: Pengenalan Flutter | Proyek jalan di emulator, struktur `lib/` rapi, README | seluruh `lib/`, `README.md` | semua |
| Job 2: Dasar Dart | Null safety, `List`/`Map`/`Set`, fungsi bantu terpisah | `utils/helpers.dart`, `data/seed_data.dart` | - |
| Job 3: OOP & async | Class model + constructor + `fromJson`/`toMap`/`copyWith`; `Future` + `async/await` + `try-catch` | `models/*.dart`, `services/*.dart`, `providers/*.dart` | Detail, Beranda |
| Job 4: Widget Flutter | `MaterialApp`, `Scaffold`, `AppBar`; Stateless & Stateful; `Text`, `Image`, tombol | `app.dart`, `screens/*.dart`, `widgets/destination_image.dart` | semua |
| Job 5: Layout dasar | `Row`, `Column`, `Container`, `Padding`, `Stack`, `Expanded` | `widgets/destination_card.dart`, `screens/detail_screen.dart` | Beranda, Detail |
| Job 6: Responsif & reusable | `GridView`/`ListView`, 5+ custom widget, `MediaQuery`, `SafeArea` | `screens/home_screen.dart`, `widgets/*.dart` | Beranda, Wishlist |
| Job 7: Form & Validasi | `Form` + `GlobalKey<FormState>`, `TextFormField` + `validator`, `TextEditingController` (di-`dispose`), Radio, Dropdown, Checkbox, Switch, Date picker, `AlertDialog` konfirmasi, SnackBar, `autovalidateMode`, `inputFormatters` (hanya angka), `maxLength`, lihat/sembunyikan sandi. Validator: nama, email (RegExp), telepon 10-15 digit, sandi min. 8 karakter, konfirmasi sandi, harga (tidak negatif), URL HTTPS, panjang minimal | `screens/register_screen.dart` (formulir lengkap), `screens/form_screen.dart`, `screens/event_form_screen.dart`, `screens/profile_screen.dart`, `screens/login_screen.dart`, `utils/helpers.dart` (validator), `widgets/app_text_field.dart`, `test/form_validation_test.dart` | Daftar, Login, Tambah/Ubah Destinasi, Tambah Event, Ubah Profil |
| Job 8: Navigasi | 20 layar, named route, kirim & kembalikan data, `Drawer` | `config/app_routes.dart`, `app.dart`, `widgets/app_drawer.dart`, `screens/form_screen.dart` | semua |
| Job 9: State management | `ChangeNotifier` + `Provider` | `providers/*.dart` | semua |
| Job 10: Penyimpanan lokal | `SharedPreferences` (tema, tampilan, ingat email, wishlist); `sqflite` (cache destinasi) | `services/prefs_service.dart`, `services/local_db_service.dart` | Pengaturan, Beranda |
| Job 11: REST API & JSON | `http` GET ke 2 API publik (Open-Meteo, Nominatim) via HTTPS, `Uri.https` + query parameter, header `User-Agent`, status 200/404/5xx, `jsonDecode`, model `fromJson` (JSON bersarang, list, nilai `null`), `FutureBuilder` (loading, empty, error + coba lagi), Future disimpan di `initState`, tombol refresh, halaman daftar -> detail cuaca, prakiraan per tanggal (`start_date`/`end_date`), timeout & exception khusus; diuji tanpa internet dengan `MockClient` | `config/api_config.dart`, `services/weather_service.dart`, `services/geocoding_service.dart`, `models/weather.dart`, `models/destination_weather.dart`, `models/geo_place.dart`, `screens/weather_list_screen.dart`, `screens/weather_detail_screen.dart`, `screens/detail_screen.dart`, `widgets/day_weather_tile.dart`, `widgets/location_search_sheet.dart`, `test/api_test.dart` | Cuaca Destinasi (daftar & detail), Detail destinasi, Rencana Perjalanan, Tambah Destinasi (cari lokasi) |
| Fitur tambahan | Cuaca per hari di rencana perjalanan, notifikasi pengingat terjadwal, bagikan destinasi/rencana, dashboard statistik admin | `widgets/day_weather_tile.dart`, `services/reminder_service.dart`, `utils/reminder_planner.dart`, `widgets/reminder_sync.dart`, `utils/share_text.dart`, `models/admin_stats.dart`, `screens/admin_dashboard_screen.dart`, `test/features_test.dart` | Rencana Perjalanan, Pengaturan, Detail, Dashboard Admin |
| Job 12: Auth & Firebase | Register, login, logout; profil & data di Firestore | `services/auth_service.dart`, `services/firestore_service.dart` | Login, Daftar, Profil |

## Model layanan cloud
Firebase sebagai **BaaS** (Backend as a Service) pada **public cloud** (Google Cloud): Authentication untuk identitas, Cloud Firestore (NoSQL) untuk data utama.

Struktur Firestore:
- `users/{uid}` -> `name`, `email`, `phone`, `createdAt`, `wishlistItems{ destId: {visited, note, plannedAt, addedAt} }`
- `destinations/{id}` -> data destinasi (lihat `models/destination.dart`)
- `destinations/{id}/reviews/{reviewId}` -> `userId`, `userName`, `rating`, `comment`, `createdAt`

## Sumber luar
- Dokumentasi resmi Flutter: https://docs.flutter.dev
- Setup Firebase untuk Flutter: https://firebase.google.com/docs/flutter/setup
- Open-Meteo API: https://open-meteo.com/en/docs
- flutter_map: https://docs.fleaflet.dev dan peta OpenStreetMap (c) OpenStreetMap contributors
- Nominatim (OpenStreetMap) Search API: https://nominatim.org/release-docs/latest/api/Search/ (data (c) OpenStreetMap contributors)
- Package: share_plus, flutter_local_notifications, timezone, provider, url_launcher, geolocator, flutter_map, latlong2, shared_preferences, sqflite, path, http, firebase_core, firebase_auth, cloud_firestore (pub.dev)
- Data contoh destinasi ditulis sendiri berdasarkan informasi umum (harga tiket hanya perkiraan).

## Sebelum mengumpulkan
```bash
flutter clean
```
Lalu ZIP folder (tanpa `build/` dan `.dart_tool/`), tambahkan folder `screenshots/` berisi tangkapan layar tiap halaman.
