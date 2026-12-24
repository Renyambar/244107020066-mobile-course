# Threat Model — Catatan Saya (`v1.3.0+4`)

Dokumen ini disusun sesuai **Modul Minggu 15 (Langkah 1 & Langkah 10)** untuk memetakan aset aplikasi **Catatan Saya**, jalur serangan, kontrol keamanan, serta tantangan skenario industri pada aplikasi Flutter.

## 1. Inventaris Permukaan Serangan

| Komponen | Detail pada Aplikasi Catatan Saya |
| --- | --- |
| **Endpoint Jaringan** | `https://generativelanguage.googleapis.com/v1beta` (Gemini SSE/generateContent), `https://jsonplaceholder.typicode.com` (klien Dio teroptimasi), dan endpoint opsional dari `--dart-define=GEMINI_API_BASE`. |
| **Penyimpanan Lokal** | `flutter_secure_storage` (`SecureKeyValueStore` untuk `ai_api_key` & `ai_daily_usage`, `SecureTokenStore` untuk `secure_session_tokens`) dan SQLite (`sqflite`) untuk daftar catatan lokal. |
| **Permission Android** | `android.permission.INTERNET` dan `android.permission.RECORD_AUDIO` (untuk fitur transkripsi suara AI dengan dialog persetujuan media). |
| **Telemetry & Monitoring** | Firebase Crashlytics dan Firebase Analytics (`beta_feedback_sent`) dengan filter sanitasi PII di [`lib/core/telemetry/telemetry_service.dart`](../lib/core/telemetry/telemetry_service.dart). |

## 2. Tabel Threat Modeling Aset (OWASP Mobile Top 10 · 2024)

| ID Aset | Aset yang Dilindungi | Aktor & Jalur Serangan | Kategori OWASP | Kontrol Sebelum Hardening | Kontrol Sesudah Hardening | Risiko Awal |
| --- | --- | --- | --- | --- | --- | --- |
| **AST-01** | Kunci API Gemini pengguna (`ai_api_key`) | Pembacaan file preferensi/backup pada perangkat *root* atau kebocoran log/URL. | M1, M9 | `FlutterSecureStorage` default tanpa opsi `encryptedSharedPreferences` eksplisit. | `AndroidOptions(encryptedSharedPreferences: true)` + header `x-goog-api-key` + `allowBackup="false"`. | **Tinggi** |
| **AST-02** | Token sesi (`access` & `refresh`) | Pencurian token di penyimpanan biasa atau kondisi *race condition* refresh menghidupkan sesi setelah logout. | M1, M3, M9 | Belum ada abstraksi `TokenStore` & manajemen generasi sesi. | `SecureTokenStore` (1 JSON record di secure storage) + `SessionLifecycleManager` dengan `generation` counter. | **Tinggi** |
| **AST-03** | Lalu lintas API & AI (`http` / `Dio`) | Serangan *Man-in-the-Middle* (MitM), *downgrade* ke HTTP cleartext, atau redirect ke origin asing. | M5 | `createOptimizedDio` belum menolak `http://` atau redirect; `AndroidManifest.xml` belum mengatur `usesCleartextTraffic="false"`. | `validateHttpsOrigin` menolak HTTP cleartext, `followRedirects: false`, `network_security_config.xml`, serta `buildPinnedDio` dengan `SecurityContext(withTrustedRoots: false)`. | **Tinggi** |
| **AST-04** | Log diagnostik, layar aplikasi, & telemetry | Kebocoran email/token/API key ke `logcat`, tangkapan layar aplikasi di *recent apps*, atau parameter Analytics/Crashlytics. | M6, M9 | `debugPrint` di `main.dart` tanpa redaksi; belum ada `FLAG_SECURE` pada build release Android. | `AppLogger.log` aktif hanya saat `kDebugMode` dengan redaksi regex; `MainActivity.kt` mengaktifkan `FLAG_SECURE` pada build non-debuggable; `sanitizeTelemetryParameters`. | **Sedang** |
| **AST-05** | Binary APK/AAB & Signing Keystore | *Reverse engineering* simbol Dart/Kotlin pada APK release atau penandatanganan rilis memakai kunci debug. | M7, M8 | `build.gradle.kts` melakukan *fallback* diam-diam ke `debug` signing jika `key.properties` tidak ada; R8/minify belum aktif. | `isMinifyEnabled = true`, `isShrinkResources = true`, `--obfuscate --split-debug-info`, dan *signing* lab hanya aktif eksplisit via `CATATAN_LAB_SIGNING=1`. | **Sedang** |
| **AST-06** | Rantai pasok dependensi (`pubspec.lock`) | Paket pihak ketiga usang, berstatus *discontinued*, atau memiliki kerentanan yang diketahui. | M2 | Belum ada audit berkala terhadap `pubspec.lock` dan catatan paket usang. | Audit `flutter pub outdated`, verifikasi lockfile, dan dokumentasi keputusan paket pada `risk-register.md`. | **Sedang** |
| **AST-07** | Basis data catatan lokal (`sqflite`) | Akses fisik ke berkas SQLite pada perangkat yang tidak terenkripsi atau melalui cadangan ADB. | M6, M9 | Data tersimpan di direktori aplikasi dengan potensi cadangan Android aktif. | `android:allowBackup="false"` memblokir cadangan ADB/cloud; data catatan tidak pernah dikirim ke telemetry. | **Rendah** |

## 3. Mini Project / Industry Challenge: Aplikasi Catatan Akademik Kampus

Sebagai skenario industri yang menyerupai aplikasi nyata di lingkungan kampus (aplikasi catatan kuliah dan asisten belajar terintegrasi AI):

1. **Tiga Aset Paling Kritis & Ancaman Relevan**
   - **Token Sesi & Kredensial Pengguna (`TokenStore`)**: rentan terhadap pencurian sesi pada perangkat ter-root (M9) dan *race condition* refresh token setelah logout (M3).
   - **Kunci API Layanan AI (`ai_api_key`)**: rentan terekstrak jika ditanam di kode sumber/riwayat Git (M1) atau disadap melalui trafik non-TLS (M5).
   - **Data Catatan & Riwayat Prompt Pengguna**: berisiko melanggar prinsip minimisasi data UU PDP No. 27 Tahun 2022 apabila tercatat ke log atau layanan telemetry pihak ketiga (M6).

2. **Dua Kontrol Wajib vs. Dua Risiko yang Diterima Secara Sadar**
   - **Kontrol Wajib**:
     1. Penyimpanan token & kunci pada OS Keystore/Keychain (`flutter_secure_storage` + `encryptedSharedPreferences: true`) dengan penghapusan atomik saat logout.
     2. Penegakan HTTPS/TLS (`usesCleartextTraffic="false"`, validasi origin, `followRedirects: false`) dan redaksi PII pada seluruh log serta telemetry.
   - **Risiko yang Diterima Secara Sadar (Tahap Praktikum/Lab)**:
     1. Penyimpanan catatan lokal `sqflite` tidak memakai enkripsi SQLCipher penuh karena data praktikum bersifat sintetis dan sudah dilindungi oleh `allowBackup="false"` serta enkripsi disk bawaan OS modern.
     2. Perlindungan terhadap perangkat yang sudah di-*root* dengan Frida/Xposed hanya bersifat *best-effort* (`FLAG_SECURE` + obfuscation) tanpa integrasi Play Integrity API berbayar.

3. **Rencana Verifikasi Satu Sprint (2 Minggu)**
   - **Hari 1–3**: Audit statis (`flutter analyze --fatal-infos`, `flutter pub outdated`, pemindaian string rahasia) dan penyusunan *threat model*.
   - **Hari 4–8**: Implementasi hardening (`TokenStore`, `validateHttpsOrigin`, `buildPinnedDio`, `AppLogger`, `network_security_config.xml`, `FLAG_SECURE`) beserta *unit/widget test* negatif.
   - **Hari 9–10**: Build release dengan `--obfuscate --split-debug-info`, verifikasi tampilan mobile, dan peninjauan *risk register* sebelum rilis.

4. **Trade-off Keamanan, Kegunaan, dan Jadwal**
   - Mengaktifkan `FLAG_SECURE` pada build release melindungi layar sensitif dari tangkapan layar tidak sah, tetapi mencegah pengguna mengambil *screenshot* catatan secara langsung saat memakai APK rilis.
   - Menunda adopsi SQLCipher dan backend otorisasi penuh menjaga jadwal praktikum tetap realistis, dengan syarat eksplisit bahwa aplikasi tidak boleh dipakai untuk data produksi/PII nyata sebelum backend otorisasi siap.
