# Minggu 13: CI/CD dan Otomatisasi — Catatan Saya

Proyek Minggu 13 melanjutkan aplikasi **Catatan Saya** dari Minggu 12 (`12-week-12-testing-quality-assurance/`) ke `13-week-13-ci-cd-automation/` dengan menerapkan pipeline **CI/CD menggunakan GitHub Actions** sesuai [Modul Minggu 13 JTI Polinema](https://jti-polinema.github.io/flutter-codelab/13-minggu-13-ci-cd-automation/index.html#0).


## Identitas Mahasiswa

| Atribut | Keterangan |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata Kuliah** | Pemrograman Mobile |
| **Program Studi** | D4 Teknik Informatika — JTI Polinema |
| **Package** | `week13_ci_cd_automation` (`1.1.0+2`) |
| **Lingkungan Lokal** | Flutter `3.47.1` · Dart `3.13.1` · OpenJDK `21.0.4` |

## Tujuan Pembelajaran

- Menjelaskan alur CI/CD dari *commit* hingga terbentuknya artefak aplikasi yang siap ditinjau.
- Membuat workflow GitHub Actions untuk pemeriksaan format, analisis statis, pengujian, dan *build* Android.
- Menyimpan `app-release.apk` dan `app-release.aab` sebagai artefak pipeline (`android-builds`).
- Menerapkan *semantic versioning*, Git tag, serta memahami batasan penyimpanan *secrets* dan keamanan konfigurasi.

## Persiapan & Adaptasi Monorepo

- **Sumber proyek:** Salinan proyek Flutter **Catatan Saya** dari Minggu 12 yang diperbarui identitas paketnya menjadi `week13_ci_cd_automation` versi `1.1.0+2` pada [`pubspec.yaml`](pubspec.yaml).
- **Letak workflow pada monorepo:** GitHub Actions hanya membaca berkas workflow dari direktori `.github/workflows/` di root repository. Oleh karena itu, berkas aktif ditempatkan di [`../.github/workflows/flutter-ci.yml`](../.github/workflows/flutter-ci.yml) dengan `defaults.run.working-directory: 13-week-13-ci-cd-automation`, filter `paths` ke folder Minggu 13, serta salinan referensi di [`workflows/flutter-ci.yml`](workflows/flutter-ci.yml).
- **Runner CI:** `ubuntu-latest` menggunakan `actions/setup-java@v5` (Temurin JDK 21) dan `subosito/flutter-action@v2` (`channel: stable`, `cache: true`).

## Pemetaan Langkah Codelab

| Langkah Modul | Penerapan pada Proyek Catatan Saya |
| --- | --- |
| **1. Memahami CI/CD, Event, dan Permission** | Workflow dipicu oleh `push` ke `main`, `pull_request` menuju `main`, dan `workflow_dispatch`. Hak akses dibatasi minimum (`permissions: contents: read`), dilengkapi `concurrency` (`cancel-in-progress: true`) agar run lama pada ref yang sama otomatis dibatalkan. |
| **2. Membuat Workflow CI Flutter & Cek Lokal** | Menjalankan `flutter pub get`, `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, dan `flutter test --coverage`. Seluruh pemeriksaan dijalankan lebih dulu di lokal sebelum *push*. |
| **3. Membangun dan Menyimpan APK/AAB** | Setelah test lulus, pipeline menjalankan `flutter build apk --release` dan `flutter build appbundle --release`, lalu mengunggah keduanya via `actions/upload-artifact@v4` ke artefak `android-builds` (`if-no-files-found: error`, `retention-days: 7`). |
| **4. Versi, Secrets, dan Keamanan** | Versi pada `pubspec.yaml` dinaikkan dari `1.0.0+1` ke `1.1.0+2` (target tag `v1.1.0`). Tidak ada API key, password, atau keystore produksi yang di-commit ke repository. |
| **5. Menjalankan & Mengevaluasi Pipeline** | Seluruh langkah CI, build APK/AAB, serta verifikasi error build Android (AGP 9.1.0 pada `android/app/build.gradle.kts`) telah diuji secara lokal dan siap dijalankan di tab **Actions** GitHub saat *push* / PR ke `main`. |

## Alur Pemeriksaan Workflow

```text
commit / pull_request (main) / workflow_dispatch
        │
        ▼
actions/checkout@v4  ──▶  actions/setup-java@v5 (JDK 21)  ──▶  subosito/flutter-action@v2 (stable)
        │
        ▼
flutter pub get
        │
        ▼
dart format --output=none --set-exit-if-changed .
        │
        ▼
flutter analyze --fatal-infos
        │
        ▼
flutter test --coverage
        │
        ▼
flutter build apk --release  ──▶  flutter build appbundle --release
        │
        ▼
actions/upload-artifact@v4  (name: android-builds, retention: 7 days)
```

> Job `test-and-build` bersifat *fail-fast*: jika format, analisis statis, atau salah satu dari 161 test gagal, proses *build* APK/AAB dan unggah artefak otomatis dihentikan.

## Output Pemeriksaan Lokal & Build Android

Seluruh perintah pada workflow telah dijalankan dan diverifikasi di lingkungan lokal:

| Tahap Pemeriksaan | Perintah | Hasil Terverifikasi |
| --- | --- | --- |
| **1. Dependensi** | `flutter pub get` | Selesai (`Got dependencies!`) |
| **2. Format Kode** | `dart format --output=none --set-exit-if-changed .` | `Formatted 89 files (0 changed) in 0.28 seconds.` |
| **3. Analisis Statis** | `flutter analyze --fatal-infos` | `No issues found! (ran in 8.0s)` |
| **4. Pengujian & Coverage** | `flutter test --coverage` | `00:46 +161: All tests passed!` · Coverage `85.8%` (`1795/2091` baris pada `coverage/lcov.info`) |
| **5. Build Release APK** | `flutter build apk --release` | `√ Built build\app\outputs\flutter-apk\app-release.apk` (`60.030.041` byte / `57.2 MB`) |
| **6. Build Release AAB** | `flutter build appbundle --release` | `√ Built build\app\outputs\bundle\release\app-release.aab` (`58.260.587` byte / `55.6 MB`) |

### Perbaikan Build Android yang Ditemukan Saat Verifikasi

Pada percobaan awal `flutter build apk --release`, Gradle gagal saat mengompilasi [`android/app/build.gradle.kts`](android/app/build.gradle.kts) karena blok `kotlin { compilerOptions { jvmTarget = ... } }` tidak dikenali pada AGP `9.1.0` tanpa plugin `org.jetbrains.kotlin.android`:

```text
e: android/app/build.gradle.kts:41:1: None of the following candidates is applicable:
fun DependencyHandler.kotlin(module: String, version: String? = ...): Any
e: android/app/build.gradle.kts:42:5: Unresolved reference 'compilerOptions'.
FAILURE: Build failed with an exception.
```

Blok `kotlin { compilerOptions { ... } }` tersebut dihapus dari [`android/app/build.gradle.kts`](android/app/build.gradle.kts) sehingga konfigurasi kembali mengikuti `compileOptions` Java 17 bawaan AGP `9.1.0`, dan kedua target rilis (`app-release.apk` serta `app-release.aab`) berhasil dibangun bersih.

## Verifikasi Tampilan Aplikasi (Layout Mobile 390×844)

Tangkapan layar diambil satu per satu menggunakan Playwright pada viewport mobile (`390×844`, `deviceScaleFactor: 2`) melalui [`tool/capture.mjs`](tool/capture.mjs) terhadap hasil `flutter build web --release`:

| Beranda (Empty State Minggu 13) | Tambah Catatan (`v1.1.0+2`) | Pencarian Catatan |
| :---: | :---: | :---: |
| <img src="screenshots/01-home-notes.png" alt="Beranda Catatan Saya Minggu 13" width="230"> | <img src="screenshots/02-tambah-catatan-ci.png" alt="Catatan Pipeline CI/CD v1.1.0+2 ditambahkan" width="230"> | <img src="screenshots/03-pencarian-catatan.png" alt="Pencarian catatan Pipeline CI/CD" width="230"> |

## Versioning dan Rencana Versi Berikutnya

- **Versi saat ini:** `1.1.0+2` di [`pubspec.yaml`](pubspec.yaml) (naik dari `1.0.0+1` pada Minggu 12; angka minor naik karena penambahan otomasi CI/CD serta perbaikan konfigurasi build Android, dan *build number* naik dari `1` ke `2`).
- **Rencana tag Git:** `v1.1.0` ditautkan pada commit hijau di branch `main` yang menghasilkan artefak `android-builds`.


| Target Versi (`pubspec.yaml`) | Tag Git | Kapan Digunakan |
| --- | --- | --- |
| `1.1.1+3` | `v1.1.1` | Perbaikan *bug* kecil (*patch*), misalnya pembaruan versi GitHub Actions atau perbaikan minor UI tanpa perubahan fitur. |
| `1.2.0+4` | `v1.2.0` | Penambahan fitur kompatibel (*minor*), misalnya workflow rilis terpisah untuk *signing* keystore produksi menggunakan GitHub Secrets. |
| `2.0.0+5` | `v2.0.0` | Perubahan besar tidak kompatibel (*major*), misalnya migrasi penyimpanan lokal ke sinkronisasi cloud dengan skema autentikasi baru. |

Setiap unggahan rilis baru wajib menaikkan *build number* (`+3`, `+4`, `+5`, dst.) agar diterima oleh Google Play maupun jalur distribusi internal.

## Keamanan, Secrets, dan Risiko yang Masih Perlu Ditangani

| Aspek | Kondisi Saat Ini | Risiko | Mitigasi Sebelum Rilis Produksi |
| --- | --- | --- | --- |
| **Android Release Signing** | [`android/app/build.gradle.kts`](android/app/build.gradle.kts) masih memakai `signingConfigs.getByName("debug")` untuk `release`. | APK/AAB bertanda tangan *debug* tidak dapat dipublikasikan ke Google Play Store. | Buat keystore produksi secara lokal, simpan keystore (base64), password, dan alias di **GitHub Actions Secrets**, lalu gunakan hanya pada workflow rilis khusus tag `v*` (bukan pada `pull_request`). |
| **API Key & `--dart-define`** | Tidak ada API key atau secret yang disimpan di repository; kunci AI dikelola di sisi klien via `flutter_secure_storage`. | Nilai yang diteruskan melalui `--dart-define` tetap dikompilasi ke biner aplikasi dan dapat diekstrak. | Gunakan `--dart-define` hanya untuk konfigurasi publik (URL endpoint, nama environment). Simpan secret server/AI di backend proxy. |
| **Izin Workflow (`permissions`)** | Workflow membatasi `permissions: contents: read` dan tidak menggunakan secret apa pun. | Jika `main` belum dilindungi *Branch Protection*, commit langsung masih dapat melewati PR. | Aktifkan *Branch Protection* pada `main` dengan *Require status checks to pass* (`test-and-build`) sebelum *merge*. |
| **Versi Action & Node.js Runner** | Menggunakan tag mayor `@v4`, `@v5`, dan `@v2`. | Tag mayor eksternal berpotensi berubah di masa depan. | Pin action penting ke *full commit SHA* pada workflow rilis produksi dan perbarui berkala ke runtime Node.js terbaru. |

## Cara Menjalankan Secara Lokal & di GitHub Actions

Menjalankan seluruh pemeriksaan CI di lokal sebelum *push*:

```powershell
cd 13-week-13-ci-cd-automation
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

Menjalankan pipeline di GitHub Actions:

1. *Commit* dan *push* perubahan (termasuk `../.github/workflows/flutter-ci.yml` dan `13-week-13-ci-cd-automation/`) ke branch fitur atau `main`.
2. Buka tab **Actions** pada repository GitHub untuk memantau job `test-and-build` atau jalankan manual lewat tombol **Run workflow** (`workflow_dispatch`).
3. Setelah seluruh *step* hijau, unduh bundel artefak **`android-builds`** (`app-release.apk` dan `app-release.aab`) dari bagian **Artifacts** pada halaman *workflow run*.

## Refleksi Praktikum

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
   Ketidaksesuaian konfigurasi Gradle pada [`android/app/build.gradle.kts`](android/app/build.gradle.kts) (blok `kotlin { compilerOptions { ... } }` yang gagal pada AGP `9.1.0`) langsung tertangkap pada tahap `flutter build apk --release` sebelum *merge*. Selain itu, pemeriksaan `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, dan `flutter test --coverage` memastikan tidak ada regresi pada 161 test maupun pelanggaran lint/format.
2. **Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?**
   Nama *step* yang gagal, *exit code* dan log kesalahan lengkap (misalnya *stack trace* Gradle atau baris error `flutter analyze`), commit SHA pemicu, serta versi toolchain (`Flutter`, `Dart`, `Java`, `AGP`, dan `Gradle`) pada runner agar kegagalan dapat direproduksi secara persis di lokal.
3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**
   Pengisian dan verifikasi *signing* keystore produksi, peninjauan izin aplikasi pada `AndroidManifest.xml`, pengujian langsung APK hasil build pada perangkat fisik/emulator Android, verifikasi `versionName`/`versionCode` serta catatan rilis, dan persetujuan manual (*manual approval*) sebelum unggah ke Google Play Console.

## Referensi Pendukung

- [Modul Minggu 13 JTI Polinema: CI/CD dan Otomatisasi](https://jti-polinema.github.io/flutter-codelab/13-minggu-13-ci-cd-automation/index.html#0)
- [GitHub Actions Documentation](https://docs.github.com/actions)
- [Continuous Delivery with Flutter](https://docs.flutter.dev/deployment/cd)
- [Build and Release an Android App](https://docs.flutter.dev/deployment/android)
- [Using Secrets in GitHub Actions](https://docs.github.com/actions/security-guides/using-secrets-in-github-actions)
- [Semantic Versioning 2.0.0](https://semver.org/)
