# Security Review & AI Challenge — Catatan Saya (`v1.3.0+4`)

Dokumen ini mencatat hasil audit statis, perbaikan hardening (sebelum/sesudah), verifikasi pengujian negatif, serta dokumentasi **AI Challenge** sesuai **Modul Minggu 15 (Langkah 7 & Langkah 8)**.

## 1. Alur Kerja Review & Pemeriksaan Awal

Pemeriksaan awal dilakukan pada proyek salinan Minggu 14 (`1.2.0+3`) sebelum hardening:
- `flutter analyze --fatal-infos`: `No issues found!`.
- Pencarian pola sensitif di `lib/` (`api_key`, `secret`, `password`, `token`, `debugPrint`, `http://`): tidak ditemukan API key atau password *hardcoded*; ditemukan `debugPrint` pada `lib/main.dart:46` yang berpotensi mencetak objek `error` mentah ke konsol.
- `flutter pub outdated --no-dev-dependencies`: teridentifikasi 4 dependensi langsung memiliki versi lebih baru (`flutter_secure_storage 9.2.4`, `cached_network_image 3.4.1`, `shimmer 3.0.0`, `cupertino_icons 1.0.9`) dan 2 paket transitif berstatus *discontinued* (`flutter_secure_storage_macos`, `js`).

## 2. Daftar Temuan & Perbaikan (Sebelum / Sesudah)

| ID | Kategori | Temuan | Bukti & Lokasi | Dampak & Severity | Mitigasi (Sebelum → Sesudah) | Verifikasi | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **SEC-001** | M1, M9, M3 | `SecureKeyValueStore` belum mengaktifkan `encryptedSharedPreferences` secara eksplisit dan belum ada abstraksi `TokenStore` dengan proteksi siklus hidup sesi. | `lib/features/ai/data/datasources/ai_service.dart` (baris 23) | Token/kunci berisiko tidak terenkripsi optimal pada beberapa perangkat Android lama atau sesi bisa aktif kembali jika refresh terlambat setelah logout. **Severity: Tinggi** | **Sebelum**: `FlutterSecureStorage()` default.<br>**Sesudah**: `AndroidOptions(encryptedSharedPreferences: true)` + `SecureTokenStore` & `SessionLifecycleManager` berbasis `generation` counter di `lib/core/security/token_store.dart`. | Unit test di `test/security_hardening_test.dart` (login, logout, refresh setelah logout, dan refresh 401/403 gagal) + widget test `SecurityCenterPage`. | **Diperbaiki** |
| **SEC-002** | M5 | Klien jaringan `Dio` dan `AiService` belum menolak skema `http://` cleartext secara terprogram, dan Android belum memiliki `network_security_config.xml`. | `lib/core/network/dio_client.dart`, `android/app/src/main/AndroidManifest.xml` | Trafik jaringan berisiko di-*downgrade* ke HTTP cleartext atau disadap melalui serangan MitM. **Severity: Tinggi** | **Sebelum**: `Dio` menerima URL apa pun dan mengikuti redirect otomatis.<br>**Sesudah**: `validateHttpsOrigin` menolak HTTP cleartext, `followRedirects: false`, `buildPinnedDio` dengan `SecurityContext(withTrustedRoots: false)` & `badCertificateCallback = false`, serta `usesCleartextTraffic="false"` + `network_security_config.xml`. | Unit test `validateHttpsOrigin` dan `buildPinnedDio` menolak sertifikat tidak tepercaya pada `test/security_hardening_test.dart`. | **Diperbaiki** |
| **SEC-003** | M6, M9 | `main.dart` mencetak error mentah via `debugPrint`, serta layar release Android belum dilindungi dari tangkapan layar atau aplikasi *recent apps*. | `lib/main.dart:46`, `android/.../MainActivity.kt` | Pesan error/stack berpotensi membocorkan detail internal atau data sensitif pada perangkat/log. **Severity: Sedang** | **Sebelum**: `debugPrint('Firebase ... $error')` tanpa guard & `MainActivity` standar.<br>**Sesudah**: `AppLogger.log` hanya aktif saat `kDebugMode` dengan redaksi email/Bearer/API key/query secret, plus `FLAG_SECURE` di `MainActivity.kt` untuk build non-debuggable. | Unit test `AppLogger.redact` di `test/security_hardening_test.dart` & inspeksi kode `MainActivity.kt`. | **Diperbaiki** |
| **SEC-004** | M7, M8 | `build.gradle.kts` melakukan *fallback* diam-diam ke kunci `debug` saat `key.properties` tidak ada, minifikasi R8 belum aktif, dan `android:allowBackup` belum dinonaktifkan. | `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml` | Binary release mudah dibongkar simbolnya, data lokal berpotensi dicadangkan via ADB, atau APK rilis tertanda kunci debug tanpa disadari. **Severity: Sedang** | **Sebelum**: `signingConfig = debug` sebagai fallback dan tanpa `isMinifyEnabled`.<br>**Sesudah**: `android:allowBackup="false"`, `isMinifyEnabled = true`, `isShrinkResources = true`, build `--obfuscate --split-debug-info=build/symbols`, dan fallback signing lab hanya jika `CATATAN_LAB_SIGNING=1`. | Verifikasi build release `flutter build apk --release --obfuscate --split-debug-info=build/symbols/apk` & assertion `AndroidManifest.xml` di test. | **Diperbaiki** |
| **SEC-005** | M2 | Dependensi `flutter_secure_storage` berada di `9.2.4` (di bawah `11.2.0`) dan terdapat paket transitif macOS/JS yang berstatus *discontinued*. | Output `flutter pub outdated --no-dev-dependencies` | Risiko kompatibilitas jangka panjang atau kerentanan pada paket lama jika tidak dipantau. **Severity: Rendah** | **Sebelum**: Belum ada catatan audit dependensi.<br>**Sesudah**: Lockfile diverifikasi dan seluruh keputusan paket dicatat pada `docs/risk-register.md` (target utama proyek adalah Android & Web). | Output `flutter pub outdated` & `flutter test` seluruhnya lulus. | **Diterima (Terdokumentasi)** |

## 3. AI Challenge: Review Keamanan dengan Verifikasi

### Prompt yang Digunakan (Sudah Disamarkan)

```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter, penyimpanan kunci API dan token lokal, Dio/http, target Android.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.

Kode (sudah disamarkan):
- SecureKeyValueStore memakai FlutterSecureStorage() default.
- createOptimizedDio(baseUrl: ...) memakai Dio tanpa validasi skema https dan followRedirects default.
- main.dart menggunakan debugPrint('... $error') pada blok catch.
- AndroidManifest.xml tidak mendefinisikan allowBackup dan usesCleartextTraffic.
```

### Hasil Review AI & Verifikasi Manual (AI Verification Checklist)

1. **Apakah temuan merujuk kode yang benar-benar ada?**  
   Ya. Keempat titik memang ada pada salinan awal Minggu 14 sebelum hardening.
2. **Saran AI yang Diterima & Diperbaiki (Refactoring Challenge)**:  
   AI menandai ketiadaan validasi skema HTTPS pada `Dio` (M5) dan ketiadaan `allowBackup="false"` / `usesCleartextTraffic="false"` (M8). Keduanya diverifikasi dan diimplementasikan pada `pinned_dio_client.dart`, `dio_client.dart`, `AndroidManifest.xml`, serta `network_security_config.xml`.
3. **Saran AI yang Ditolak / Dikoreksi setelah Verifikasi**:  
   - AI menyarankan memindahkan penyimpanan kunci Gemini dari `SharedPreferences` ke `flutter_secure_storage`, padahal kode `AiService` sudah menggunakan `flutter_secure_storage` sejak Minggu 10 (false positive konteks parsial); perbaikan yang sebenarnya diperlukan adalah mengaktifkan `AndroidOptions(encryptedSharedPreferences: true)` dan menambah `TokenStore` terpisah.
   - AI menyarankan mem-pin sertifikat statis untuk seluruh domain termasuk domain pihak ketiga yang tidak dikendalikan mahasiswa; saran ini ditolak untuk domain eksternal dinamis dan diganti dengan penyediaan utilitas `buildPinnedDio` yang mengizinkan pinning pada origin terkendali dengan `SecurityContext(withTrustedRoots: false)` serta dokumentasi rotasi sertifikat.
