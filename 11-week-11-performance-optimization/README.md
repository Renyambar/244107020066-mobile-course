# Minggu 11: Optimasi Performa Flutter

Proyek Minggu 11 melanjutkan aplikasi **Catatan Saya** (Minggu 5–10, *feature-first Clean Architecture* + Riverpod 3) dengan fokus pada **profiling CPU & memori**, **pengurangan widget rebuild**, **lazy loading & pagination**, **optimasi gambar (`CachedNetworkImage`)**, serta **optimasi jaringan & caching (`Dio` + Stale-While-Revalidate)**.

| | |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata kuliah** | Pemrograman Mobile |
| **Package** | `week11_performance_optimization` |
| **Modul** | [Minggu 11 — Optimasi Performa] |

---

## Tangkapan Layar (Layout Mobile 390×844)

| Beranda Teroptimasi | Referensi Belajar (Pagination + SWR) | Performance Lab (Benchmark) | Asisten AI (`RepaintBoundary`) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/01-home-optimized.png" width="190" alt="Halaman utama Catatan Saya teroptimasi"> | <img src="screenshots/02-gallery-cached-image.png" width="190" alt="Halaman Referensi Belajar dengan CachedNetworkImage dan SWR"> | <img src="screenshots/03-perf-lab.png" width="190" alt="Halaman Performance Lab"> | <img src="screenshots/04-chat-repaint-boundary.png" width="190" alt="Halaman Asisten Catatan dengan RepaintBoundary"> |
| `01-home-optimized.png` | `02-gallery-cached-image.png` | `03-perf-lab.png` | `04-chat-repaint-boundary.png` |

### Perbandingan Profiling (Before vs After)

| Performance Baseline (`before-profile.png`) | Performance Optimized (`after-profile.png`) | Memory Baseline (`memory-before.png`) | Memory Optimized (`memory-after.png`) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/before-profile.png" width="190" alt="Baseline frame time dan jank"> | <img src="screenshots/after-profile.png" width="190" alt="Optimized frame time 0 jank"> | <img src="screenshots/memory-before.png" width="190" alt="Baseline heap memory naik"> | <img src="screenshots/memory-after.png" width="190" alt="Optimized heap memory stabil"> |
| Avg: `16.14 ms` · Jank: `11/24` | Avg: `1.81 ms` · Jank: `0/24` | Peak: `27.96 MB` · Retained: `12 MB` | Stabil pasca-GC · Retained: `0 MB` |

---

## Ringkasan Implementasi per Langkah Modul

1. **Profiling CPU & Memori (Langkah 3 & 7):**
   - Pelacakan metrik rebuild, cache hit/miss, retry jaringan, dan snapshot `ImageCache` melalui [`PerfMetricsTracker`](lib/core/performance/perf_metrics.dart) serta halaman [`PerfLabPage`](lib/features/performance/presentation/pages/perf_lab_page.dart) (`/perf`).
   - Pengukuran frame time & heap memory sebelum dan sesudah optimasi via [`tool/profile_cdp.mjs`](tool/profile_cdp.mjs).
2. **Mengurangi Widget Rebuild (Langkah 4):**
   - Penggunaan `ref.watch(notesProvider.select(...))` di [`NotesPage`](lib/features/notes/presentation/pages/notes_page.dart).
   - Ekstraksi widget `const` (`_NoteLeadingIcon`, `_NoteTimestampRow`) dan isolasi paint menggunakan `RepaintBoundary` di [`NoteTile`](lib/features/notes/presentation/widgets/note_tile.dart) dan [`ChatMessageBubble`](lib/features/ai/presentation/widgets/chat_message_bubble.dart).
3. **Lazy Loading, Pagination, & Optimasi Gambar (Langkah 5):**
   - Pagination *infinite scroll* dengan `ScrollController` pada [`NotesPage`](lib/features/notes/presentation/pages/notes_page.dart) (`_pageSize = 15`) dan [`GalleryPage`](lib/features/gallery/presentation/pages/gallery_page.dart) (`pageSize = 10`).
   - Pembatasan memori `PaintingBinding.instance.imageCache` (`100` entri, `50 MB`) di [`configureImageCache`](lib/core/performance/image_cache_config.dart).
   - `CachedNetworkImage` (`memCacheWidth: 300`, `memCacheHeight: 200`, `fadeInDuration: 200 ms`) dengan placeholder `Shimmer` di [`GalleryPage`](lib/features/gallery/presentation/pages/gallery_page.dart).
4. **Optimasi Jaringan & Caching (Langkah 6):**
   - Klien [`createOptimizedDio`](lib/core/network/dio_client.dart) dengan header kompresi `Accept-Encoding: gzip, br` dan `RetryInterceptor` (maks. 3 retry: `1s, 2s, 5s`).
   - Strategi **Stale-While-Revalidate** di [`GalleryRepository`](lib/features/gallery/data/gallery_repository.dart) menggunakan [`SwrCacheStore`](lib/core/network/dio_client.dart).
5. **Dokumentasi & Tugas Utama (Langkah 7 & 8):**
   - Temuan profiling baseline: [`docs/performance-findings.md`](docs/performance-findings.md)
   - Laporan optimasi, metrik before/after, dan refleksi: [`docs/performance-report.md`](docs/performance-report.md)

---

## Bukti (`flutter analyze` + `flutter test`)

```text
$ flutter analyze
Analyzing 11-week-11-performance-optimization...
No issues found!

$ flutter test --reporter compact
00:14 +150: All tests passed!
```
