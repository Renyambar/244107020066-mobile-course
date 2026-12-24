import 'package:flutter/painting.dart';

/// Konfigurasi batas memori cache gambar sesuai modul Minggu 11 (Langkah 5).
///
/// Membatasi jumlah dan ukuran byte `PaintingBinding.instance.imageCache`
/// mencegah lonjakan memori native saat menampilkan banyak thumbnail.
void configureImageCache({
  int maxEntries = 100,
  int maxBytes = 50 << 20, // 50 MB
}) {
  final cache = PaintingBinding.instance.imageCache;
  cache.maximumSize = maxEntries;
  cache.maximumSizeBytes = maxBytes;
}

/// Ringkasan penggunaan cache gambar saat ini untuk observabilitas di Perf Lab.
class ImageCacheSnapshot {
  const ImageCacheSnapshot({
    required this.currentSize,
    required this.maximumSize,
    required this.currentSizeBytes,
    required this.maximumSizeBytes,
    required this.liveImageCount,
  });

  factory ImageCacheSnapshot.capture() {
    final cache = PaintingBinding.instance.imageCache;
    return ImageCacheSnapshot(
      currentSize: cache.currentSize,
      maximumSize: cache.maximumSize,
      currentSizeBytes: cache.currentSizeBytes,
      maximumSizeBytes: cache.maximumSizeBytes,
      liveImageCount: cache.liveImageCount,
    );
  }

  final int currentSize;
  final int maximumSize;
  final int currentSizeBytes;
  final int maximumSizeBytes;
  final int liveImageCount;
}
