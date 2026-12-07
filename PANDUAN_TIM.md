# Panduan Kerja Tim - WisataJogja

## 1. Firebase: satu proyek untuk satu kelompok
Cukup **satu** proyek Firebase untuk seluruh kelompok (jangan buat sendiri-sendiri, supaya data dan akun sama).

**Pemilik proyek** (1 orang):
1. Buat proyek baru di https://console.firebase.google.com (disarankan proyek baru khusus proyek akhir).
2. Aktifkan Authentication -> Email/Password, buat Firestore, tempel isi `firestore.rules` di tab Rules.
3. Jalankan `flutterfire configure`, lalu **komit** hasilnya: `lib/firebase_options.dart` dan `android/app/google-services.json`.
   (Ini konfigurasi klien, bukan rahasia, dan memang boleh dikumpulkan sesuai instruksi proyek.)
4. Undang anggota: Firebase Console -> ikon roda gigi -> **Users and permissions** -> **Add member** (peran *Editor*). Hanya perlu bila anggota ingin membuka console.

**Anggota lain**: tidak perlu `flutterfire configure` lagi. Cukup clone, `flutter pub get`, `flutter run`.

## 2. Git & GitHub
Pemilik repo:
```bash
git init
git add .
git commit -m "Initial commit: WisataJogja"
git branch -M main
git remote add origin https://github.com/<user>/wisata-jogja.git
git push -u origin main
```
Gunakan repo **Private**. Tambah anggota: GitHub repo -> **Settings -> Collaborators -> Add people**.

Anggota:
```bash
git clone https://github.com/<user>/wisata-jogja.git
cd wisata-jogja
flutter pub get
flutter run
```

### Alur harian (hindari bentrok)
```bash
git checkout main && git pull          # ambil versi terbaru
git checkout -b fitur/<nama-fitur>     # satu cabang per tugas
# ... kerjakan, lalu:
git add .
git commit -m "Tambah: <deskripsi singkat>"
git push -u origin fitur/<nama-fitur>
```
Buka **Pull Request** di GitHub, anggota lain mereview, lalu **Merge**. Jangan push langsung ke `main` dan jangan mengedit file yang sama bersamaan tanpa koordinasi.

Setiap anggota harus punya **commit atas namanya sendiri** (cek `git config user.name` dan `user.email`). Ini bukti kontribusi bila dosen bertanya.

## 3. Saran pembagian tugas (sesuaikan)
| Anggota | Fokus | File utama |
|---|---|---|
| La D'Raz | Autentikasi + Firestore + penyimpanan lokal | `services/auth_service.dart`, `firestore_service.dart`, `local_db_service.dart`, `screens/login`, `register`, `profile` |
| Mulisa | UI: layout, widget reusable, navigasi | `widgets/`, `screens/home`, `wishlist`, `settings`, `app_drawer` |
| Mohamad Rizka | REST API, detail, ulasan, form CRUD, state management | `weather_service.dart`, `screens/detail`, `form`, `providers/` |

Semua anggota tetap harus paham seluruh aplikasi (bisa ditanya dosen saat demo).

## 4. Daftar periksa sebelum mengumpulkan
- [ ] `flutter pub get` dan `flutter run` berhasil di komputer anggota lain
- [ ] Isi bagian Job 7 dan Job 11 di tabel `README.md`
- [ ] Ambil screenshot tiap halaman ke folder `screenshots/`
- [ ] `flutter clean`, lalu ZIP tanpa `build/` dan `.dart_tool/`
- [ ] Nama berkas: `TIN6145_ProyekAkhir_Kelompok1_WisataJogja.zip` dan `.pptx`
- [ ] Tidak ada file rahasia (service account, kata sandi) di dalam ZIP

## 5. Masalah umum
| Masalah | Solusi |
|---|---|
| `Permission denied` dari Firestore | Rules belum dipublish, atau belum login |
| Login gagal `configuration-not-found` / `operation-not-allowed` | Email/Password belum diaktifkan di Authentication |
| `minSdkVersion` error | Set `minSdk = 23` di `android/app/build.gradle(.kts)` |
| Layar "Setup Firebase diperlukan" | `firebase_options.dart` masih placeholder, jalankan `flutterfire configure` atau ambil dari repo |
