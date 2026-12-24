# Laporan Minggu 8 — Mid Project Review: Capsee

- **Nama:** Reny Ambarwati
- **NIM:** 244107020066
- **Kelas:** TI-3F

## 1. Ruang Lingkup Review

| Item | Keterangan |
| --- | --- |
| Proyek | Capsee (`capsee_mobile/capsee`) |
| Teknologi | Flutter untuk aplikasi mobile dan FastAPI untuk backend |
| Remote | `https://github.com/Adhityayusuf/capsee.git` |
| Branch yang direview | `fix/improve-ui-mobile` |
| Commit terakhir | `0e5094e` — `edit:fix foto lahan & profile user` |
| Jumlah commit | 251 |
| Struktur kode | 76 file Dart di `lib/`, 11 file test di `test/` (34 deklarasi `test`/`testWidgets`) |
| Status working tree | Bersih, tidak ada perubahan kode |

## 2. Ringkasan Proyek

Capsee adalah aplikasi petani cabai yang mencakup:

- autentikasi (registrasi, login, validasi, persetujuan syarat);
- dashboard kebun, cuaca, rekomendasi, dan daftar lahan;
- data lahan dan detail lahan;
- scan tanaman berbasis model ML;
- riwayat aktivitas;
- jadwal perawatan;
- rekomendasi penanganan;
- notifikasi;
- pengaturan akun, tampilan, dan halaman legal.

Dokumentasi internal yang tersedia di repo Capsee: `docs/fitur.md`, `docs/test-case.md`, `design/README.md`, dan `README.md` proyek. Fitur Utama pada README sudah sesuai dengan struktur folder `lib/` dan arah aplikasi.

### Hal yang sudah baik

- Pemisahan kode cukup jelas: `lib/core/`, `lib/models/`, `lib/screens/`, `lib/services/`, `lib/widgets/`.
- Sudah ada validator bersama untuk email, nama, dan kata sandi di `lib/core/validators.dart`.
- Sudah ada 11 file test, termasuk test untuk API client, ML inference, kualitas gambar, tampilan, dan navigasi.
- Preferensi tema dan ukuran huruf sudah dipusatkan di `AppearancePreferences` (`lib/core/appearance_preferences.dart`).
- Sudah ada workflow untuk deploy backend dan jadwal VM di `.github/workflows/`.
- Dokumentasi fitur dan test case tersedia di folder `docs/`.

## 3. Metode Review

1. Membaca riwayat Git, branch aktif, dan commit terakhir tanpa mengubah repo.
2. Membaca kode pada `lib/core/`, `lib/services/`, `lib/screens/`, dan `test/`.
3. Memeriksa workflow CI di `.github/workflows/`.
4. Memetakan temuan ke prinsip code review: kebenaran, konsistensi, keterujian, persistensi data, dan kesiapan CI.

## 4. Temuan Review

### Temuan 1 — Validasi nomor HP tidak konsisten dan terlalu longgar (Prioritas Tinggi)

Lokasi:

- `lib/core/validators.dart` baris 35–41
- `lib/screens/akun/edit_profil_screen.dart` baris 206–211
- `lib/screens/auth/lengkapi_identitas_screen.dart` baris 196–202

Masalah:

- `validatePhone` di `validators.dart` hanya memeriksa awalan `0` dan panjang 9–13 karakter. Fungsi ini **tidak memeriksa bahwa isinya angka**, sehingga nilai seperti `abcdefghij` lolos, sementara nomor lokal yang diawali `0` justru ditolak.
- `EditProfileScreen._validatePhone` dan `LengkapiIdentitasScreen._validateHp` memiliki aturan sendiri: menghapus semua karakter non-digit lalu memeriksa jumlah digit 9–15. Artinya `081234567890` diterima, tetapi input yang mengandung huruf seperti `abc081234567` juga bisa lolos setelah hurufnya dibuang.
- Akibatnya ada dua aturan berbeda untuk data yang sama, dan pesan validasi berpotensi tidak sesuai dengan format yang diterima di layar.

Dampak: nomor HP tidak valid bisa tersimpan, sementara pengguna dengan format wajar bisa mendapat penolakan yang membingungkan.

Rekomendasi:

- Gunakan satu validator bersama untuk semua form.
- Validasi karakter yang diizinkan (angka, `+`, spasi, `-`, tanda kurung) dan jumlah digit 9–15.
- Tambahkan unit test untuk input valid, huruf, simbol, awalan `0`, nomor terlalu pendek/panjang, dan nomor dengan pemisah.

### Temuan 2 — Checkbox "Ingat akun di perangkat ini" belum berfungsi (Prioritas Tinggi)

Lokasi: `lib/screens/auth/login_screen.dart` baris 27 dan 163–187.

Masalah:

- `_rememberMe` hanya menyimpan status checkbox di state widget.
- Tidak ada penyimpanan email/identitas ke `SharedPreferences` dan tidak ada pemuatan kembali saat layar login dibuka.
- Setelah aplikasi ditutup atau layar dibuat ulang, checkbox kembali `false` dan email tidak terisi.

Dampak: fitur yang terlihat di UI tidak memberi perilaku nyata kepada pengguna.

Rekomendasi:

- Simpan email yang berhasil login ketika checkbox aktif, dan hapus simpanan saat checkbox dimatikan.
- Muat kembali email tersimpan pada inisialisasi halaman login lalu set `_rememberMe = true`.
- Jangan pernah menyimpan kata sandi di perangkat.
- Tambahkan test untuk alur simpan, muat ulang, dan hapus preferensi.

### Temuan 3 — Tombol ganti tema di dashboard tidak tersimpan (Prioritas Tinggi)

Lokasi: `lib/screens/home/dashboard_screen.dart` baris 615–628.

Masalah:

- `_themeToggle` hanya mengubah `themeMode.value` di memori.
- `AppearancePreferences.save` sudah ada dan dipakai dari halaman pengaturan di `lib/screens/akun/akun_screen.dart` baris 366, tetapi tombol ganti tema cepat di dashboard tidak memanggilnya.
- Tema yang dipilih lewat ikon dashboard akan hilang setelah aplikasi dimulai ulang.

Dampak: perilaku tema berbeda tergantung dari mana pengguna menggantinya.

Rekomendasi:

- Panggil `AppearancePreferences.save(themeMode: nextMode)` saat tombol dashboard ditekan.
- Pastikan nilai yang disimpan sama dengan nilai yang diterapkan ke `themeMode.value`.
- Tambahkan test persistensi untuk jalur dashboard, bukan hanya jalur halaman pengaturan.

### Temuan 4 — Cache fallback wilayah bersifat permanen dan test wilayah bergantung jaringan (Prioritas Menengah)

Lokasi:

- `lib/services/wilayah_service.dart` baris 24, 257–259, dan 298–329
- `test/tambah_lahan_wilayah_test.dart` baris 13, 40, dan 56

Masalah:

- `_provCache`, `_kotaCache`, dan `_kecCache` diisi juga dengan hasil fallback offline ketika fetch gagal.
- Sekali perangkat offline atau API timeout, daftar offline tersimpan di cache. Percobaan ulang pada sesi yang sama akan langsung mengembalikan cache offline tanpa mencoba jaringan lagi.
- `tambah_lahan_wilayah_test.dart` memakai halaman `TambahLahanPage` secara langsung dan menunggu `pumpAndSettle`, padahal halaman tersebut memanggil layanan wilayah yang mengakses API emsifa dengan timeout 20 detik.
- Test meng-hardcode teks `Pilih provinsi (10 tersedia)`. Saat lingkungan test online dan API mengembalikan 38 provinsi, teks tersebut tidak muncul; saat offline, test dapat menunggu timeout lebih lama.

Dampak: data wilayah bisa basi sampai aplikasi di-restart, dan test menjadi flaky/tidak deterministik.

Rekomendasi:

- Pisahkan hasil sukses online dan fallback offline. Cache hanya hasil online yang valid; jangan jadikan fallback offline sebagai cache permanen, atau beri mekanisme kedaluwarsa/retry.
- Buat layanan wilayah dapat diinjeksi (misalnya `WilayahService` dengan fetcher/HTTP client yang bisa diganti).
- Pada widget test, suntikkan data palsu/deterministik dan hindari panggilan jaringan nyata.
- Tambahkan unit test untuk kasus sukses online, gagal lalu fallback, dan percobaan ulang setelah jaringan kembali.

### Temuan 5 — Kode orientasi gambar belum memiliki test (Prioritas Menengah)

Lokasi: `lib/core/image_orientation.dart` baris 13–44.

Masalah:

- Commit terakhir menambahkan `normalizeImageOrientation` dan `normalizeImageOrientationSync`, tetapi tidak ada file test yang menguji `image_orientation.dart`.
- Daftar test yang ada: `activity_log_test.dart`, `api_client_test.dart`, `appearance_settings_test.dart`, `bottom_nav_test.dart`, `dashboard_header_test.dart`, `image_quality_validator_test.dart`, `jadwal_cuaca_test.dart`, `legal_screens_test.dart`, `ml_inference_test.dart`, `tambah_lahan_wilayah_test.dart`, dan `widget_test.dart`.

Dampak: perubahan logika EXIF di masa depan bisa merusak orientasi foto tanpa terdeteksi otomatis.

Rekomendasi:

- Tambahkan unit test untuk `normalizeImageOrientationSync` dengan minimal kasus:
  - JPEG EXIF orientation 6 (dimensi lebar/tinggi setelah rotasi),
  - JPEG tanpa EXIF atau orientation 1 (byte/dimensi tetap aman),
  - PNG,
  - data gambar tidak valid (mengembalikan input tanpa crash).
- Pertimbangkan test quality encoder agar hasil kompresi tetap wajar.

### Temuan 6 — Format kode belum konsisten dan akan menggagalkan cek format CI (Prioritas Tinggi untuk kesiapan CI)

Perintah yang dijalankan:

```powershell
dart format --output=none --set-exit-if-changed lib test
```

Hasil:

- Exit code `1`.
- Sebanyak **52 dari 87 file Dart** di `lib/` dan `test/` akan berubah jika diformat.
- Contoh file yang terdeteksi: `lib/core/app_text.dart`, `lib/core/app_theme.dart`, `lib/core/ml/chili_object_validator.dart`, `lib/core/ml/disease_data.dart`, `lib/core/ml/image_preprocessor.dart`, `lib/core/ml/inference_result.dart`, `lib/core/ml/model_loader.dart`, `lib/core/ml/yolo_detector.dart`, dan file lainnya.

Dampak: jika CI menambahkan `dart format --output=none --set-exit-if-changed lib test`, pipeline langsung gagal. Selain itu diff review menjadi bising jika perbaikan logika dicampur dengan perubahan format.

Rekomendasi:

- Jalankan `dart format lib test` dalam commit terpisah dengan tipe `style:` atau `chore:`, tanpa mencampurnya dengan perubahan perilaku.
- Tambahkan pengecekan format sebagai langkah CI setelah format bersih.

### Temuan 7 — Belum ada CI khusus Flutter (Prioritas Menengah)

Lokasi: `.github/workflows/`.

Saat ini hanya ada:

- `deploy-backend.yml`
- `schedule-capsee-vm.yml`

Belum ada workflow yang menjalankan `flutter pub get`, pengecekan format, `flutter analyze`, dan `flutter test` untuk aplikasi Flutter.

Dampak: regresi kode, format, dan hasil test tidak otomatis terdeteksi sebelum merge.

Rekomendasi:

- Tambahkan workflow CI Flutter yang memakai versi Flutter/Dart yang sesuai dengan proyek.
- Jalankan langkah: setup Flutter, `flutter pub get`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --no-pub`, dan `flutter test --no-pub`.
- Pastikan workflow berjalan pada pull request dan push ke branch utama.

### Catatan kecil (Prioritas Rendah)

- `pubspec.yaml` masih memakai deskripsi bawaan `"A new Flutter project."`; sebaiknya diganti dengan deskripsi Capsee.
- README proyek masih mencantumkan TODO untuk tautan distribusi Relay dan GitHub Releases.
- Riwayat commit cukup aktif, tetapi beberapa pesan memakai pola campuran seperti `edit:fix ...`, `fix:edit ...`, dan `edit:delete ...`. Untuk konsistensi, gunakan format Conventional Commits yang lebih seragam (`fix:`, `feat:`, `docs:`, `test:`, `refactor:`, `style:`, `chore:`).

## 5. Checklist Kesiapan Mid Project Review

| No | Item | Status | Bukti/Catatan |
| --- | --- | --- | --- |
| 1 | Audit Git dan branch aktif | Selesai | Branch `fix/improve-ui-mobile`, commit `0e5094e`, working tree bersih, 251 commit |
| 2 | Riwayat commit terdokumentasi | Selesai | Commit terakhir dan pola pesan sudah dicatat |
| 3 | Struktur dan dokumentasi proyek dipahami | Selesai | README, `docs/fitur.md`, `docs/test-case.md`, struktur `lib/` |
| 4 | Review kode inti dan layar utama | Selesai | 7 temuan dan beberapa catatan kecil terdokumentasi |
| 5 | Cek format otomatis | Gagal | `dart format --output=none --set-exit-if-changed lib test` exit 1; 52 file berbeda |
| 6 | `flutter analyze` | Belum terverifikasi | `flutter pub get` tertahan saat unduhan dependensi di lingkungan review |
| 7 | `flutter test` | Belum terverifikasi | Alasan sama seperti analyze; hasil test tidak diklaim lulus |
| 8 | CI Flutter (format, analyze, test) | Belum ada | Workflow yang ada hanya backend deploy dan jadwal VM |
| 9 | Perbaikan kode Capsee | Tidak dilakukan | Review ini read-only; laporan hanya ditulis di README sesuai lingkup |
| 10 | Push/PR dan peer review GitHub | Tidak diverifikasi | Tidak ada akses/verifikasi GitHub pada sesi review ini; jangan disajikan sebagai sudah selesai |

## 6. Prioritas Tindak Lanjut

1. **Bersihkan format** dalam commit terpisah, lalu tambahkan cek format di CI.
2. **Perbaiki validasi nomor HP** dengan satu validator bersama dan unit test.
3. **Implementasikan persistensi** untuk checkbox "Ingat akun di perangkat ini" dan tombol tema dashboard, lalu tambahkan test.
4. **Refactor `WilayahService`** agar layanan dapat diinjeksi, cache tidak menyimpan fallback offline secara permanen, dan widget test wilayah berjalan deterministik tanpa jaringan.
5. **Tambahkan test orientasi gambar** untuk `normalizeImageOrientationSync`.
6. **Tambahkan CI Flutter** dan jalankan `flutter analyze --no-pub` serta `flutter test --no-pub` sampai hijau di lingkungan pengembangan.

## 7. Kesimpulan

Secara struktur dan cakupan fitur, Capsee sudah memiliki fondasi proyek yang lengkap: pemisahan lapisan, validator bersama, preferensi tampilan terpusat, dokumentasi fitur/test case, dan beberapa test otomatis. Namun untuk kesiapan mid project review, masih ada beberapa hal yang perlu ditindaklanjuti, terutama konsistensi format (52 file), validasi nomor HP, fitur persistensi yang belum berfungsi, test wilayah yang bergantung jaringan, belum adanya test orientasi gambar, dan belum adanya CI Flutter.
