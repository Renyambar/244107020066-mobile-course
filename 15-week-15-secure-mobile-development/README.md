# Minggu 15: Secure Mobile Development — Catatan Saya

Proyek Minggu 15 melanjutkan aplikasi **Catatan Saya** dari Minggu 14 (`14-week-14-deployment-monitoring/`) ke `15-week-15-secure-mobile-development/` versi **`1.3.0+4`** sesuai [Modul Minggu 15 JTI Polinema](https://jti-polinema.github.io/flutter-codelab/15-minggu-15-secure-mobile-development/index.html#0).

## Identitas Mahasiswa

| Atribut | Keterangan |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata Kuliah** | Pemrograman Mobile |
| **Program Studi** | D4 Teknik Informatika — JTI Polinema |
| **Package** | `week15_secure_mobile_development` (`1.3.0+4`) |
| **Lingkungan Lokal** | Flutter `3.47.1` · Dart `3.13.1` · JDK `21` |

## Pemetaan Langkah Codelab & Output

| Langkah Modul | Penerapan & Output pada Proyek Catatan Saya |
| --- | --- |
| **1. OWASP Mobile Top 10 & Threat Modeling** | Inventaris endpoint, penyimpanan lokal, permission (`INTERNET`, `RECORD_AUDIO`), pemetaan 7 aset ke M1–M10, serta skenario *Industry Challenge* pada [`docs/threat-model.md`](docs/threat-model.md). |
| **2. Secure Storage & Manajemen Kredensial** | Menambahkan [`TokenStore` & `SessionLifecycleManager`](lib/core/security/token_store.dart) berbasis `flutter_secure_storage` dengan `AndroidOptions(encryptedSharedPreferences: true)` serta proteksi `generation` counter agar refresh tertunda tidak menghidupkan sesi setelah logout. |
| **3. Manajemen Secrets & Konfigurasi** | Kunci API Gemini tidak ditanam di kode/Git, disimpan di `SecureKeyValueStore` dengan `encryptedSharedPreferences: true`, dan dikirim via header `x-goog-api-key` (bukan query string). Konfigurasi publik memakai `--dart-define` (`GEMINI_API_BASE`, `GEMINI_MODEL`). |
| **4. Keamanan API & Certificate Pinning** | Menambahkan [`validateHttpsOrigin` & `buildPinnedDio`](lib/core/network/pinned_dio_client.dart) (`SecurityContext(withTrustedRoots: false)`, `badCertificateCallback = false`, `followRedirects: false`), memperketat [`createOptimizedDio`](lib/core/network/dio_client.dart) & [`AiService`](lib/features/ai/data/datasources/ai_service.dart), serta menambahkan [`network_security_config.xml`](android/app/src/main/res/xml/network_security_config.xml). |
| **5. Hardening Build & Rantai Pasok** | Mengaktifkan `isMinifyEnabled = true`, `isShrinkResources = true`, serta *explicit lab signing* (`CATATAN_LAB_SIGNING=1`) di [`android/app/build.gradle.kts`](android/app/build.gradle.kts); mengaudit dependensi dengan `flutter pub outdated`; membangun APK rilis dengan `--obfuscate --split-debug-info=build/symbols/apk`. |
| **6. Privacy, Data Minimization, & Kepatuhan** | Menambahkan [`AppLogger`](lib/core/security/app_logger.dart) (hanya aktif saat `kDebugMode` dengan redaksi email, Bearer, API key, dan query secret), menjaga filter sanitasi PII di [`telemetry_service.dart`](lib/core/telemetry/telemetry_service.dart), serta mengaktifkan `FLAG_SECURE` di [`MainActivity.kt`](android/app/src/main/kotlin/com/renyambar/week10_ai_notes/MainActivity.kt) untuk build release. |
| **7–8. Security Review & AI Challenge** | Mendokumentasikan 5 temuan (`SEC-001` s.d. `SEC-005`), bukti sebelum/sesudah, serta audit verifikasi saran AI pada [`docs/security-review.md`](docs/security-review.md). |
| **9. Testing & Verifikasi Keamanan** | Menambahkan halaman interaktif [`SecurityCenterPage`](lib/features/security/presentation/pages/security_center_page.dart) (`/security`), unit test negatif di [`test/security_hardening_test.dart`](test/security_hardening_test.dart), dan widget test di [`test/security_center_page_test.dart`](test/security_center_page_test.dart). |
| **10. Tugas, Risk Register, & Refleksi** | Menyusun [`docs/risk-register.md`](docs/risk-register.md) berisi 6 risiko sisa (`R-01` s.d. `R-06`), pemilik, pemicu peninjauan ulang, dan justifikasi penerimaan risiko. |

## Output Pemeriksaan Lokal & Artefak Build (`1.3.0+4`)

| Tahap Pemeriksaan | Perintah | Hasil Terverifikasi |
| --- | --- | --- |
| **1. Audit Dependensi** | `flutter pub outdated --no-dev-dependencies` | `flutter_secure_storage 9.2.4`, `cached_network_image 3.4.1`, `shimmer 3.0.0`, `cupertino_icons 1.0.9`; tercatat di `risk-register.md` (`R-05`). |
| **2. Format Kode** | `dart format --output=none --set-exit-if-changed lib test integration_test` | `Formatted 100 files (0 changed) in 0.30 seconds.` |
| **3. Analisis Statis** | `flutter analyze --fatal-infos` | `No issues found! (ran in 2.2s)` |
| **4. Pengujian & Coverage** | `flutter test --coverage` | `00:35 +175: All tests passed!` · Coverage **86,3%** (`2224/2578` baris) |
| **5. Build Release Obfuscated APK** | `CATATAN_LAB_SIGNING=1 flutter build apk --release --obfuscate --split-debug-info=build/symbols/apk` | `√ Built build\app\outputs\flutter-apk\app-release.apk` (`58.360.343` byte / `55.7 MB`) |
| **6. Debug Symbols (Obfuscation)** | `build/symbols/apk/` | `app.android-arm.symbols` (`2.751.836` B), `app.android-arm64.symbols` (`3.207.960` B), `app.android-x64.symbols` (`3.208.280` B) |


## Verifikasi Tampilan Aplikasi (Layout Mobile 390×844)

Tangkapan layar diambil satu per satu (satu proses browser per skenario lalu ditutup) menggunakan Playwright pada viewport mobile (`390×844`, `deviceScaleFactor: 2`) melalui [`tool/capture.mjs`](tool/capture.mjs) terhadap hasil `flutter build web --release`:

| Beranda Hardened (`v1.3.0+4`) | Halaman Security Center | Simulasi Siklus Hidup Token | Uji Negatif Origin & Redaksi Log |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/01-home-hardened.png" alt="Beranda Catatan Saya Minggu 15 v1.3.0+4" width="190"> | <img src="screenshots/02-security-center.png" alt="Halaman Security Center" width="190"> | <img src="screenshots/03-token-lifecycle.png" alt="Simulasi login dan rotasi token 401" width="190"> | <img src="screenshots/04-negative-checks.png" alt="Hasil uji negatif HTTP cleartext ditolak dan redaksi log" width="190"> |

## Cara Menjalankan Pemeriksaan Lokal

```powershell
cd 15-week-15-secure-mobile-development
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test --coverage
$env:CATATAN_LAB_SIGNING = "1"
flutter build apk --release --obfuscate --split-debug-info=build/symbols/apk
```

## Refleksi Praktikum

1. **Risiko keamanan apa yang paling berdampak pada aplikasi dan mengapa?**  
   Penyimpanan token/kunci yang tidak terenkripsi optimal serta trafik jaringan tanpa penolakan cleartext/validasi HTTPS merupakan risiko paling berdampak karena langsung membuka celah pencurian kredensial (M1, M5, M9).
2. **Kontrol mana yang gagal atau belum ada, dan bagaimana prioritas perbaikannya?**  
   Sebelumnya belum ada `TokenStore` terpisah dengan proteksi generasi sesi, `EncryptedSharedPreferences` belum diaktifkan eksplisit, `Dio` belum menolak `http://` cleartext, dan `AndroidManifest.xml` belum menonaktifkan `allowBackup`. Perbaikan diprioritaskan pada penyimpanan kredensial & validasi transport terlebih dahulu, lalu diikuti hardening build (`FLAG_SECURE`, R8, obfuscation).
3. **Bagian mana dari hasil AI yang ditolak setelah verifikasi, dan apa alasannya?**  
   Saran memindahkan kunci Gemini dari `SharedPreferences` ditolak karena kode sejak Minggu 10 sudah memakai `flutter_secure_storage`. Saran mem-pin sertifikat statis pada domain pihak ketiga juga ditolak karena aplikasi tidak mengendalikan jadwal rotasi sertifikat Google.
4. **Risiko sisa apa yang diterima, dan dengan justifikasi apa?**  
   Risiko ketiadaan backend otorisasi nyata (`R-01`), perangkat ter-*root* (`R-02`), dan belum tersedianya pengujian runtime di perangkat Android fisik (`R-06`) diterima khusus untuk skala praktikum dengan data sintetis non-PII serta dicatat lengkap pada [`docs/risk-register.md`](docs/risk-register.md).
