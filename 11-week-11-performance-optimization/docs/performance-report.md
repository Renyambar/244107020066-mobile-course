# Laporan Optimasi Performa — Minggu 11

**Proyek:** Catatan Saya (`week11_performance_optimization`)  
**Basis:** Lanjutan aplikasi *Catatan Saya AI* (Minggu 10, *feature-first Clean Architecture* + Riverpod 3)  
**Dokumen Temuan:** [`docs/performance-findings.md`](performance-findings.md)

---

## 1. Baseline Metrics (Before)

| Metrik | Baseline (`before-profile` / `memory-before`) | Keterangan |
| --- | --- | --- |
| Rata-rata Frame Time | **16.14 ms** (profile) / **15.49 ms** (memory) | Mendekati batas 16.67 ms (60 FPS) |
| Frame Jank (`> 16.67 ms`) | **11 / 24** hingga **13 / 24** | Terjadi frame drop saat beban kerja tinggi |
| Tren Memori Heap | **17.13 MB → 27.96 MB** (naik monoton) | **12 MB** buffer tertahan tanpa pembersihan |
| Micro-benchmark Alokasi | **1.00 ms** | Alokasi objek berulang di loop render |

![Baseline Performance Profile](../screenshots/before-profile.png)
![Baseline Memory Profile](../screenshots/memory-before.png)

---

## 2. Optimasi yang Diterapkan & Alasan Pemilihan

1. **Mengurangi Widget Rebuild (`const`, Ekstrak Widget, `RepaintBoundary`, Riverpod `select`)**
   - **Implementasi:**
     - [`lib/features/notes/presentation/pages/notes_page.dart`](../lib/features/notes/presentation/pages/notes_page.dart): menggunakan `ref.watch(notesProvider.select(...))` untuk `totalCount` dan `hasNotes` agar `NotesPage` tidak rebuild untuk perubahan field yang tidak relevan.
     - [`lib/features/notes/presentation/widgets/note_tile.dart`](../lib/features/notes/presentation/widgets/note_tile.dart): membungkus kartu dengan `RepaintBoundary` serta mengekstrak `_NoteLeadingIcon` dan `_NoteTimestampRow` sebagai widget terpisah dengan `const` constructor.
     - [`lib/features/ai/presentation/widgets/chat_message_bubble.dart`](../lib/features/ai/presentation/widgets/chat_message_bubble.dart): membungkus bubble dengan `RepaintBoundary` agar pembaruan token streaming AI tidak memicu repaint pada pesan lain.
   - **Alasan:** Menekan biaya `build()` dan `paint()` pada UI Thread secara langsung tanpa mengubah logika bisnis di lapisan domain.

2. **Lazy Loading, Pagination, dan Optimasi Gambar**
   - **Implementasi:**
     - Pagination *infinite scroll* pada [`NotesPage`](../lib/features/notes/presentation/pages/notes_page.dart) (`_pageSize = 15`, `ScrollController` listener) dan [`GalleryPage`](../lib/features/gallery/presentation/pages/gallery_page.dart) (`pageSize = 10`).
     - Batas memori `PaintingBinding.instance.imageCache` di [`lib/core/performance/image_cache_config.dart`](../lib/core/performance/image_cache_config.dart) (`maximumSize = 100`, `maximumSizeBytes = 50 MB`) yang dipanggil di [`lib/main.dart`](../lib/main.dart).
     - `CachedNetworkImage` dengan `memCacheWidth: 300`, `memCacheHeight: 200`, `fadeInDuration: 200 ms`, dan placeholder `Shimmer.fromColors` di [`GalleryPage`](../lib/features/gallery/presentation/pages/gallery_page.dart).
   - **Alasan:** Membatasi jumlah widget yang dibangun sekaligus dan mencegah GPU/Raster Thread mendekode gambar berukuran penuh.

3. **Optimasi Jaringan & Caching (`Dio` + Retry + Stale-While-Revalidate)**
   - **Implementasi:**
     - [`lib/core/network/dio_client.dart`](../lib/core/network/dio_client.dart): konfigurasi `Dio` (`connectTimeout: 10s`, `receiveTimeout: 15s`, header `Accept-Encoding: gzip, br`), `RetryInterceptor` (maks. 3 kali dengan delay `1s, 2s, 5s`), dan `SwrCacheStore`.
     - [`lib/features/gallery/data/gallery_repository.dart`](../lib/features/gallery/data/gallery_repository.dart): pola **Stale-While-Revalidate** (mengembalikan cache segera jika ada, revalidasi di background, dan fallback lokal saat offline).
   - **Alasan:** Mempercepat waktu tampil data berulang (*cache hit*) dan menjaga ketahanan aplikasi saat koneksi tidak stabil.

4. **Pencegahan Memory Leak (`dispose` & `ref.onDispose`)**
   - **Implementasi:** Pembersihan `ScrollController.removeListener` + `dispose()` pada `NotesPage` dan `GalleryPage`, serta `ref.onDispose` untuk `PerfMetricsTracker`, `Dio`, dan `GoRouter` di [`lib/app/dependencies.dart`](../lib/app/dependencies.dart) dan [`lib/app/router.dart`](../lib/app/router.dart).

---

## 3. Hasil Verifikasi (After)

| Metrik | Before | After | Perubahan |
| --- | --- | --- | --- |
| Rata-rata Frame Time | 16.14 ms | **1.81 ms** | **Turun 88.8%** (jauh di bawah budget 16.67 ms) |
| Frame Jank (`> 16.67 ms`) | 11 / 24 frame | **0 / 24 frame** | **100% bebas jank** pada sampel uji |
| Retained Buffer | 12 MB | **0 MB** | Tidak ada objek tertahan pasca-navigasi |
| Heap Pasca-GC (`memory-after`) | Naik monoton ke 27.96 MB | **Stabil (30.19 → 25.57 MB)** | GC bekerja normal tanpa kebocoran |
| Micro-benchmark `PerfLabPage` | 1.00 ms | **0.001 ms** | **1000.0× lebih cepat** dengan `const` |

![Optimized Performance Profile](../screenshots/after-profile.png)
![Optimized Memory Profile](../screenshots/memory-after.png)

---

## 4. Refleksi

1. **Optimasi mana yang memberikan dampak terbesar dan mengapa?**  
   Mengurangi alokasi berulang dan rebuild yang tidak perlu (`const` widget, Riverpod `select`, dan `RepaintBoundary`) memberikan dampak paling langsung pada UI Thread karena langsung menurunkan waktu `build` + `paint` per frame dari kisaran ~16 ms menjadi ~1.81 ms (0 jank). Untuk skenario jaringan dan gambar, strategi *Stale-While-Revalidate* dan `memCacheWidth`/`memCacheHeight` memberikan dampak besar pada responsivitas persepsi pengguna dan stabilitas memori.

2. **Bagaimana Anda memverifikasi bahwa optimasi benar-benar bekerja (bukan placebo)?**  
   Verifikasi dilakukan secara kuantitatif melalui tiga jalur: (a) pengukuran Chrome DevTools Protocol (`Performance.getMetrics` + frame timing) sebelum dan sesudah optimasi, (b) micro-benchmark langsung di `PerfLabPage`, dan (c) unit/widget test otomatis di [`test/week11_performance_test.dart`](../test/week11_performance_test.dart) yang menguji batas `ImageCache`, jumlah retry Dio, cache hit/miss SWR, dan pagination 15 item awal.

3. **Trade-off apa yang Anda hadapi (misalnya kompleksitas kode vs performa)?**  
   Menambahkan `SwrCacheStore`, `RetryInterceptor`, `ScrollController` pagination, dan `RepaintBoundary` menambah jumlah kelas serta boilerplate dibanding pemanggilan API atau `ListView` polos. Selain itu, penggunaan `select` pada Riverpod menuntut ketelitian agar tidak melewatkan field state yang sebenarnya dibutuhkan UI.

4. **Kapan sebaiknya optimasi *premature* dihindari?**  
   Optimasi kompleks seperti *custom cache layer*, *sharding* list, atau isolasi `RepaintBoundary` di setiap elemen kecil sebaiknya dihindari saat fitur masih dalam tahap prototipe awal dan belum memiliki data profiling. Terapkan prinsip dasar yang murah sejak awal (`const` constructor, `ListView.builder`, `dispose()`), lalu lakukan optimasi lanjutan hanya setelah bottleneck terkonfirmasi oleh profiler.
