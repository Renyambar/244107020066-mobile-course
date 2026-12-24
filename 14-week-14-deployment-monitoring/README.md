# Minggu 14: Deployment dan Monitoring — Catatan Saya

Proyek Minggu 14 melanjutkan aplikasi **Catatan Saya** dari Minggu 13 (`13-week-13-ci-cd-automation/`) ke `14-week-14-deployment-monitoring/` menjadi kandidat rilis beta **`1.2.0+3`** sesuai [Modul Minggu 14 JTI Polinema](https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index.html#0).

## Identitas Mahasiswa

| Atribut | Keterangan |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata Kuliah** | Pemrograman Mobile |
| **Program Studi** | D4 Teknik Informatika — JTI Polinema |
| **Package** | `week14_deployment_monitoring` (`1.2.0+3`) |
| **Lingkungan Lokal** | Flutter `3.47.1` · Dart `3.13.1` · JDK `21` |

## Tujuan Pembelajaran

- Menjelaskan alur kandidat rilis dari pipeline CI hingga pengujian beta terbatas.
- Menyiapkan versi aplikasi (`1.2.0+3`) serta Android App Bundle (AAB) bertanda tangan rilis untuk pengujian internal.
- Mengonfigurasi Firebase Crashlytics (`FlutterError.onError`, `PlatformDispatcher.instance.onError`) dan event Firebase Analytics non-sensitif (`beta_feedback_sent`).
- Meninjau sinyal rilis, mencatat keterbatasan demonstrasi alternatif, dan menentukan keputusan rilis berbasis bukti di [`docs/release-report.md`](docs/release-report.md).
- Menggunakan AI secara bertanggung jawab saat menganalisis log yang sudah disamarkan.

## Pemetaan Langkah Codelab & Output

| Langkah Modul | Penerapan & Output pada Proyek Catatan Saya |
| --- | --- |
| **1. Dari CI ke Rilis Beta** | Menyalin proyek Minggu 13 (`1.1.0+2`), menaikkan versi menjadi `1.2.0+3` di [`pubspec.yaml`](pubspec.yaml), serta menyiapkan workflow [`flutter-week14-ci.yml`](../.github/workflows/flutter-week14-ci.yml) (dan salinan referensi di [`workflows/flutter-week14-ci.yml`](workflows/flutter-week14-ci.yml)). |
| **2. Menyiapkan Kandidat Rilis & Build AAB** | Menjalankan `dart format`, `flutter analyze --fatal-infos`, `flutter test --coverage` (**167/167 lulus**, coverage **86,4%**), mengonfigurasi *upload keystore* lokal (`android/key.properties`, gitignored), serta membangun `app-release.aab` (`58.7 MB`) dan `app-release.apk` (`58.9 MB`). |
| **3. Track Pengujian & Alternatif Privat** | Karena akses Google Play Console, `google-services.json`, dan perangkat Android fisik/emulator tidak tersedia di lingkungan lokal, keterbatasan dan demonstrasi alternatifnya didokumentasikan jujur di [`docs/release-report.md`](docs/release-report.md). |
| **4. Mengonfigurasi Crashlytics & Analytics** | Menambahkan `firebase_core: ^5.3.0`, `firebase_crashlytics: ^6.2.0`, `firebase_analytics: ^13.2.0`, plugin Gradle kondisional di [`android/app/build.gradle.kts`](android/app/build.gradle.kts), handler error global di [`lib/main.dart`](lib/main.dart), serta [`lib/core/telemetry/telemetry_service.dart`](lib/core/telemetry/telemetry_service.dart) dengan filter PII. |
| **5. Verifikasi Telemetry & Triage** | Membangun halaman [`BetaMonitoringPage`](lib/features/monitoring/presentation/pages/beta_monitoring_page.dart) (`/monitoring`) untuk menguji event `beta_feedback_sent`, error non-fatal `BetaTelemetryCheckException`, dan dialog konfirmasi crash fatal, disertai 6 test di [`test/telemetry_service_test.dart`](test/telemetry_service_test.dart). |
| **6. Laporan Rilis & Refleksi** | Menyusun [`docs/release-report.md`](docs/release-report.md) berisi bukti build, temuan perbaikan JVM target `17` vs `21`, keputusan rilis (**HOLD** hingga verifikasi perangkat), dan log audit AI tanpa PII. |

## Output Pemeriksaan Lokal & Artefak Build (`1.2.0+3`)

| Tahap Pemeriksaan | Perintah | Hasil Terverifikasi |
| --- | --- | --- |
| **1. Dependensi** | `flutter pub add firebase_core firebase_crashlytics firebase_analytics` | Selesai (`firebase_core ^5.3.0`, `firebase_crashlytics ^6.2.0`, `firebase_analytics ^13.2.0`) |
| **2. Format Kode** | `dart format --output=none --set-exit-if-changed .` | `Formatted 93 files (0 changed) in 0.29 seconds.` |
| **3. Analisis Statis** | `flutter analyze --fatal-infos` | `No issues found! (ran in 3.4s)` |
| **4. Pengujian & Coverage** | `flutter test --coverage` | `00:28 +167: All tests passed!` · Coverage **86,4%** (`2021/2340` baris) |
| **5. Build Release AAB** | `flutter build appbundle --release` | `√ Built build\app\outputs\bundle\release\app-release.aab` (`61.592.886` byte / `58.7 MB`) |
| **6. Build Release APK** | `flutter build apk --release` | `√ Built build\app\outputs\flutter-apk\app-release.apk` (`61.783.891` byte / `58.9 MB`) |

## Verifikasi Tampilan Aplikasi (Layout Mobile 390×844)

Tangkapan layar diambil satu per satu menggunakan Playwright pada viewport mobile (`390×844`, `deviceScaleFactor: 2`) melalui [`tool/capture.mjs`](tool/capture.mjs) terhadap hasil `flutter build web --release`:

| Beranda Beta (`v1.2.0+3`) | Halaman Beta Monitoring | Verifikasi Analytics & Non-Fatal | Dialog Konfirmasi Crash Fatal |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/01-home-beta.png" alt="Beranda Catatan Saya Beta v1.2.0+3" width="190"> | <img src="screenshots/02-beta-monitoring.png" alt="Halaman Beta Monitoring v1.2.0+3" width="190"> | <img src="screenshots/03-analytics-nonfatal.png" alt="Log event beta_feedback_sent dan error non-fatal" width="190"> | <img src="screenshots/04-fatal-crash-dialog.png" alt="Dialog konfirmasi uji crash fatal" width="190"> |

## Cara Menjalankan Pemeriksaan Lokal

```powershell
cd 14-week-14-deployment-monitoring
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build appbundle --release
flutter build apk --release
```

## Refleksi Praktikum

1. **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**  
   Sebelum memperluas distribusi, dibutuhkan bukti bahwa seluruh pemeriksaan otomatis (`dart format`, `flutter analyze --fatal-infos`, seluruh unit/widget test, serta build AAB bertanda tangan rilis) lulus pada commit bertag, alur utama aplikasi telah diuji pada perangkat Android nyata tanpa crash organik, event Analytics serta laporan Crashlytics terverifikasi pada dashboard tanpa kebocoran PII, dan fitur simulasi uji crash fatal sudah dinonaktifkan untuk build produksi.

2. **Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?**  
   Keputusan diambil berdasarkan data objektif: metrik *crash-free users/sessions*, jumlah pengguna terdampak, tingkat keparahan bug pada alur utama, serta hasil reproduksi yang dicocokkan dengan *stack trace*. Jika masih ada hambatan kritis atau bukti verifikasi perangkat dan dashboard belum lengkap (seperti kondisi lokal saat ini), perluasan rilis **ditahan (*hold*)** sampai seluruh *exit criteria* terpenuhi.

3. **Data apa yang tidak perlu dikirim ke layanan monitoring?**  
   Informasi pribadi (PII) dan kredensial tidak boleh dikirim ke Firebase Analytics, Crashlytics, maupun AI: alamat email, password, NIM/NIK, nomor telepon, isi catatan atau prompt AI pengguna, API key, access/refresh token, header `Authorization`/cookie, serta URL privat yang memuat parameter sensitif. Layanan monitoring cukup menerima nama event terstruktur (`beta_feedback_sent`), nama layar (`monitoring`), rating kategori, versi build (`1.2.0+3`), dan *stack trace* non-sensitif.

## Referensi Pendukung

- [Modul Minggu 14 JTI Polinema: Deployment dan Monitoring](https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index.html#0)
- [Flutter: Build and release an Android app](https://docs.flutter.dev/deployment/android)
- [Google Play: Internal testing](https://support.google.com/googleplay/android-developer/answer/9845334)
- [Firebase Crashlytics for Flutter](https://firebase.google.com/docs/crashlytics/get-started?platform=flutter)
- [Firebase Analytics for Flutter](https://firebase.google.com/docs/analytics/get-started?platform=flutter)
- [Firebase App Distribution](https://firebase.google.com/docs/app-distribution/android/distribute-cli)
