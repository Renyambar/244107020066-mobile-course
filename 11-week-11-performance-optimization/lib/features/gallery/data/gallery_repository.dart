import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/performance/perf_metrics.dart';
import '../domain/study_reference.dart';

/// Hasil pengambilan halaman referensi beserta sumber datanya (`cache` vs `network`).
class GalleryPageResult {
  const GalleryPageResult({
    required this.items,
    required this.fromCache,
    required this.hasMore,
  });

  final List<StudyReference> items;
  final bool fromCache;
  final bool hasMore;
}

/// Repository referensi belajar dengan strategi **Stale-While-Revalidate**
/// (Langkah 6 modul Minggu 11).
class GalleryRepository {
  GalleryRepository({
    required this._dio,
    required this._cacheStore,
    this._metrics,
    this.pageSize = 10,
    this.maxPages = 5,
  });

  final Dio _dio;
  final SwrCacheStore _cacheStore;
  final PerfMetricsTracker? _metrics;
  final int pageSize;
  final int maxPages;

  /// Mengambil halaman [page] (1-indexed) menggunakan strategi SWR:
  /// 1. Baca cache terlebih dahulu jika ada (`cacheHits++`).
  /// 2. Fetch data segar via Dio (`?fields` / `_page` & `_limit` payload kecil).
  /// 3. Fallback ke cache atau dataset lokal jika jaringan tidak tersedia.
  Future<GalleryPageResult> fetchPage(
    int page, {
    void Function(List<StudyReference> fresh)? onRevalidated,
  }) async {
    if (page > maxPages) {
      return const GalleryPageResult(
        items: <StudyReference>[],
        fromCache: false,
        hasMore: false,
      );
    }

    final cacheKey = 'gallery_page_$page';
    final cachedEntry = _cacheStore.read(cacheKey);
    final cachedItems = cachedEntry?.data as List<StudyReference>?;

    if (cachedItems != null && cachedItems.isNotEmpty) {
      _metrics?.recordCacheHit();
      // Revalidasi di background tanpa memblokir UI (Stale-While-Revalidate).
      unawaitedRevalidate(page, cacheKey, onRevalidated);
      return GalleryPageResult(
        items: cachedItems,
        fromCache: true,
        hasMore: page < maxPages,
      );
    }

    _metrics?.recordCacheMiss();
    try {
      final fresh = await _fetchFromNetwork(page);
      _cacheStore.write(cacheKey, fresh);
      return GalleryPageResult(
        items: fresh,
        fromCache: false,
        hasMore: page < maxPages && fresh.isNotEmpty,
      );
    } catch (_) {
      final fallback = _localFallbackPage(page);
      _cacheStore.write(cacheKey, fallback);
      return GalleryPageResult(
        items: fallback,
        fromCache: true,
        hasMore: page < maxPages,
      );
    }
  }

  void unawaitedRevalidate(
    int page,
    String cacheKey,
    void Function(List<StudyReference> fresh)? onRevalidated,
  ) {
    _fetchFromNetwork(page).then((fresh) {
      _cacheStore.write(cacheKey, fresh);
      onRevalidated?.call(fresh);
    }).catchError((_) {});
  }

  Future<List<StudyReference>> _fetchFromNetwork(int page) async {
    final response = await _dio.get<List<dynamic>>(
      '/posts',
      queryParameters: <String, dynamic>{
        '_page': page,
        '_limit': pageSize,
      },
    );
    final raw = response.data ?? const <dynamic>[];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(StudyReference.fromJson)
        .toList(growable: false);
  }

  List<StudyReference> _localFallbackPage(int page) {
    final start = (page - 1) * pageSize + 1;
    const topics = <String>[
      'Flutter Rendering Pipeline',
      'Const Widget & Rebuild Isolation',
      'RepaintBoundary & Layer Tree',
      'Riverpod Select Optimization',
      'ListView.builder Lazy Viewport',
      'Infinite Scroll Pagination',
      'CachedNetworkImage & MemCache',
      'Stale-While-Revalidate Cache',
      'Dio Retry & Compression',
      'DevTools Memory & Leak Dispose',
    ];
    return List<StudyReference>.generate(pageSize, (index) {
      final id = start + index;
      final topic = topics[(id - 1) % topics.length];
      return StudyReference(
        id: id,
        title: '$topic (#$id)',
        summary:
            'Ringkasan optimasi performa mobile: target frame budget 16,67 ms (60 FPS) dengan beban memori terkendali.',
        category: id.isEven ? 'Caching' : 'Rendering',
        imageUrl: 'https://picsum.photos/seed/catatan-$id/300/200',
      );
    }, growable: false);
  }
}
