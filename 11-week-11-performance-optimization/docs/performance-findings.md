# Temuan Profiling Performa (Baseline) — Minggu 11

Dokumen ini mencatat hasil identifikasi bottleneck performa pada aplikasi **Catatan Saya** (basis proyek Minggu 10) berdasarkan skenario uji: membuka daftar catatan, melakukan pencarian/filter, menavigasi ke halaman referensi & asisten AI, serta menggulir daftar secara cepat.

---

## Ringkasan Pengukuran Baseline

Pengukuran baseline dilakukan menggunakan Chrome DevTools Protocol (`tool/profile_cdp.mjs`) pada viewport mobile **390×844** dan micro-benchmark Dart di [`PerfLabPage`](../lib/features/performance/presentation/pages/perf_lab_page.dart):

| Metrik Baseline | Nilai Terukur | Ambang Target (60 FPS) |
| --- | --- | --- |
| Rata-rata waktu frame (`Avg Frame`) | **16.14 ms** (dan **15.49 ms** pada skenario memori) | `< 16.67 ms` |
| Jumlah frame jank (`> 16.67 ms`) | **11 / 24 frame** (skenario frame) · **13 / 24 frame** (skenario memori) | `0 frame` |
| Tren penggunaan heap (`JSHeap`) | Naik monoton **17.13 MB → 27.96 MB** (**12 MB** buffer tertahan) | Stabil / turun pasca-GC |
| Micro-benchmark alokasi berulang (5.000×) | **1.00 ms** per siklus alokasi | `< 0.05 ms` dengan `const` |

---

## Masalah Performa yang Teridentifikasi

### 1. Widget Rebuild Berlebih pada Halaman Daftar & Chat Streaming
- **Gejala:** Pada `NotesPage` sebelumnya, seluruh `notesProvider` (`AsyncValue<List<Note>>`) di-watch langsung di root `build()`. Setiap kali ada pembaruan state atau navigasi, AppBar dan seluruh subtree ikut ter-rebuild. Selain itu, ikon leading dan baris timestamp di dalam `NoteTile` belum dipisah menjadi widget `const` tersendiri, serta `ChatMessageBubble` belum diisolasi dengan `RepaintBoundary` saat token streaming AI masuk.
- **Dampak pada UI Thread:** Pekerjaan `build()` dan `paint()` menyentuh area yang lebih luas dari yang berubah, meningkatkan risiko frame melewati budget **16.67 ms**.

### 2. Daftar Catatan Tanpa Pagination (Load & Render Sekaligus)
- **Gejala:** Seluruh daftar catatan langsung diteruskan ke `ListView.builder` tanpa batas halaman awal (*infinite scroll pagination*).
- **Dampak:** Saat jumlah catatan tumbuh puluhan hingga ratusan, seluruh daftar diproses sekaligus saat pencarian/filter dan membangun seluruh tree item di awal tanpa pemuatan bertahap.

### 3. Gambar & Payload Jaringan Tanpa Resize Memori dan Tanpa Caching
- **Gejala:** Pemuatan gambar jaringan tanpa `memCacheWidth`/`memCacheHeight` dan tanpa batas `PaintingBinding.instance.imageCache` membuat Raster Thread mendekode tekstur pada resolusi penuh. Sementara itu, request HTTP berulang tanpa interceptor cache menyebabkan latency jaringan berulang dan gagal seketika saat gangguan koneksi sementara.
- **Dampak pada Memori & Raster Thread:** Tekanan memori meningkat dan request jaringan berulang memboroskan kuota serta baterai.

### 4. Risiko Retensi Memori (Controller & Listener)
- **Gejala:** Jika `ScrollController`, `TextEditingController`, atau `Dio`/`ChangeNotifier` tidak dibersihkan pada `dispose()` / `ref.onDispose()`, referensi objek terus tertahan di heap saat pengguna berpindah halaman berulang kali (terlihat pada skenario baseline memori dengan **12 MB** buffer tertahan).
