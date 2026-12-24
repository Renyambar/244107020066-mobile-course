# Release Report — Kandidat Beta `1.2.0+3` (Catatan Saya)

**Aplikasi:** Catatan Saya (`week14_deployment_monitoring`)  
**Versi Kandidat:** `1.2.0+3` (`versionName: 1.2.0`, `versionCode: 3`)  
**Tanggal Evaluasi:** 24 Desember 2026  
**Penanggung Jawab:** Reny Ambarwati (NIM `244107020066`, Kelas `TI-3F`)  

---

## 1. Ringkasan Kandidat Rilis & Status Distribusi

Kandidat rilis beta `1.2.0+3` disiapkan dari proyek Minggu 13 (`1.1.0+2`) dengan penambahan integrasi **Firebase Crashlytics** (`^6.2.0`), **Firebase Analytics** (`^13.2.0`), **Firebase Core** (`^5.3.0`), lapisan sanitasi PII (`sanitizeTelemetryParameters`), halaman verifikasi **Beta Monitoring** (`/monitoring`), serta konfigurasi *upload signing* rilis Android lokal.

### Bukti Pemeriksaan & Artefak Build

| Item | Perintah / Sumber | Hasil Terverifikasi |
| --- | --- | --- |
| **Format Kode** | `dart format --output=none --set-exit-if-changed .` | Lulus — `93 files (0 changed)` |
| **Analisis Statis** | `flutter analyze --fatal-infos` | Lulus — `No issues found! (ran in 3.4s)` |
| **Unit & Widget Test** | `flutter test --coverage` | Lulus — **167 test passed**, coverage **86,4%** (`2021/2340` baris) |
| **Android App Bundle** | `flutter build appbundle --release` | `build/app/outputs/bundle/release/app-release.aab` (`61.592.886` byte / `58.7 MB`) |
| **SHA-256 AAB** | `Get-FileHash ... -Algorithm SHA256` | `CC156E1218A87B34C40279F387C025F5EE6AC8B49F86B4B4BC4C2225781A84C9` |
| **Android APK Release** | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` (`61.783.891` byte / `58.9 MB`) |
| **SHA-256 APK** | `Get-FileHash ... -Algorithm SHA256` | `725CC23B012D823F31A40BBCC0E34FAF8CBFF22468D36D6E9801EAE60C6F4E15` |
| **Release Signing** | `android/key.properties` + `upload-keystore.jks` | Dikonfigurasi lokal dan dikecualikan dari Git (`.gitignore`) |

### Demonstrasi Alternatif & Keterbatasan Layanan

Sesuai ketentuan modul (*"Jika akses layanan tidak tersedia, dokumentasikan demonstrasi alternatif dan keterbatasannya. Jangan membuat bukti dashboard atau distribusi yang tidak benar-benar dilakukan"*):

- **Layanan yang tidak tersedia di lingkungan lokal:** akun Google Play Console, project Firebase aktif (`android/app/google-services.json`), `firebase` / `flutterfire` CLI, serta perangkat/emulator Android (`adb`).
- **Demonstrasi alternatif yang dijalankan:**
  1. Konfigurasi `firebase_core`, `firebase_crashlytics`, `firebase_analytics`, plugin Gradle `com.google.gms.google-services` & `com.google.firebase.crashlytics` (aktif kondisional saat `google-services.json` tersedia), serta handler `FlutterError.onError` dan `PlatformDispatcher.instance.onError` di `lib/main.dart`.
  2. Pembangunan artefak rilis **AAB** dan **APK** bertanda tangan *upload keystore* lokal.
  3. Verifikasi alur telemetry non-sensitif (`beta_feedback_sent`), error non-fatal (`BetaTelemetryCheckException`), dan dialog konfirmasi crash fatal melalui halaman **Beta Monitoring** (`/monitoring`) dalam mode demonstrasi lokal pada build web (`390×844`) serta 6 unit/widget test di `test/telemetry_service_test.dart`.
- **Keterbatasan:** Pengiriman payload nyata ke server Google Analytics / Crashlytics serta instalasi *over-the-air* pada perangkat fisik Android belum dapat diverifikasi sebelum `google-services.json` dan akses track distribusi tersedia.

---

## 2. Hasil Uji, Temuan, dan Analisis Dampak

### Temuan 1 — Ketidaksesuaian Target JVM Java vs Kotlin saat Build Rilis

- **Gejala:** Pada percobaan pertama `flutter build appbundle --release`, task `:app:compileReleaseKotlin` gagal karena `compileReleaseJavaWithJavac` menargetkan Java `17`, sedangkan Kotlin compiler bawaan JDK 21 menargetkan `21`.
- **Log yang disamarkan (tanpa path/identitas sensitif):**
  ```text
  Execution failed for task ':app:compileReleaseKotlin'.
  > Inconsistent JVM-target compatibility detected for tasks 'compileReleaseJavaWithJavac' (17) and 'compileReleaseKotlin' (21).
  ```
- **Dampak:** Tinggi (*blocker* rilis) — artefak AAB dan APK tidak dapat dibangun.
- **Perbaikan:** Menambahkan blok `tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach { compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) } }` pada `android/app/build.gradle.kts`, kemudian memverifikasi ulang `flutter build appbundle --release` dan `flutter build apk --release` hingga sukses.

### Temuan 2 — Kegagalan Test Navigasi Akibat Label Versi Baru

- **Gejala:** `test/app_navigation_test.dart` gagal mencari teks `'Offline-first · Minggu 13'` setelah header `NotesPage` diperbarui ke `'Beta v1.2.0+3 · Minggu 14'`.
- **Dampak:** Rendah (regresi test UI lokal).
- **Perbaikan:** Memperbarui ekspektasi pada `test/app_navigation_test.dart` dan memverifikasi seluruh **167 test** lulus.

### Temuan 3 — Risiko Kepatuhan Privasi pada Parameter Telemetry

- **Gejala potensial:** Pengguna atau developer dapat secara tidak sengaja mengirim `email`, `token`, `api_key`, `nim`, `user_id`, atau isi catatan ke Analytics/Crashlytics.
- **Mitigasi:** Fungsi `sanitizeTelemetryParameters` di `lib/core/telemetry/telemetry_service.dart` memblokir daftar key sensitif dan menyamarkan pola email, Bearer/API key, serta query token pada string, diverifikasi oleh unit test di `test/telemetry_service_test.dart`.

---

## 3. Keputusan Rilis & Langkah Berikutnya

- **Keputusan Saat Ini:** **HOLD (Tahan Perluasan Distribusi)** untuk rilis publik/beta eksternal.
- **Alasan Berbasis Bukti:**
  1. Seluruh gerbang kualitas lokal (`dart format`, `flutter analyze --fatal-infos`, 167 unit/widget test, serta build AAB/APK bertanda tangan) sudah lulus.
  2. Namun, verifikasi dashboard Firebase Crashlytics/Analytics nyata dan uji instalasi perangkat Android melalui Internal Testing / Firebase App Distribution belum dijalankan karena kredensial layanan belum terpasang.
- **Langkah Berikutnya (Exit Criteria sebelum Continue):**
  1. Menjalankan `flutterfire configure` dengan project Firebase uji dan menempatkan `google-services.json` secara lokal (tanpa di-commit).
  2. Mengunggah `app-release.aab` ke Google Play Console (*Internal testing*) atau `app-release.apk` ke Firebase App Distribution, lalu menguji pada perangkat Android uji.
  3. Memverifikasi event `beta_feedback_sent` dan error non-fatal muncul pada dashboard Firebase sesuai versi `1.2.0+3` tanpa PII.
  4. Menonaktifkan/menyembunyikan tombol uji crash fatal sebelum promosi ke track produksi dan menaikkan `versionCode` jika ada perbaikan.

---

## 4. Catatan Penggunaan AI & Verifikasi

- **Konteks yang Diberikan ke AI (Disamarkan):**
  - AI hanya menerima cuplikan pesan error Gradle (`Inconsistent JVM-target compatibility`), struktur rute Flutter, dan daftar parameter telemetry non-sensitif.
  - Tidak ada keystore, password `key.properties`, API key Gemini, email pribadi, token, atau URL privat yang dibagikan.
- **Verifikasi Saran AI:**
  - Perubahan `jvmTarget = JVM_17` pada `android/app/build.gradle.kts` diverifikasi dengan menjalankan `flutter build appbundle --release` dan `flutter build apk --release` hingga exit code `0`.
  - Implementasi `sanitizeTelemetryParameters` dan `BetaMonitoringPage` diverifikasi dengan 6 unit/widget test baru di `test/telemetry_service_test.dart`, `flutter analyze --fatal-infos`, serta tangkapan layar layout mobile `390×844`.
