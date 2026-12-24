import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/dependencies.dart';
import '../../../../core/performance/image_cache_config.dart';

/// Halaman Perf Lab (`/perf`) untuk memantau metrik optimasi secara langsung:
/// - Batas memori `PaintingBinding.instance.imageCache`
/// - Cache hit/miss & retry jaringan Dio
/// - Jumlah rebuild widget yang terlacak
class PerfLabPage extends ConsumerStatefulWidget {
  const PerfLabPage({super.key});

  @override
  ConsumerState<PerfLabPage> createState() => _PerfLabPageState();
}

class _PerfLabPageState extends ConsumerState<PerfLabPage> {
  ImageCacheSnapshot _imageCache = ImageCacheSnapshot.capture();
  String? _benchmarkSummary;

  void _refreshSnapshot() {
    setState(() {
      _imageCache = ImageCacheSnapshot.capture();
    });
  }

  void _runMicroBenchmark() {
    const iterations = 5000;
    final swUnoptimized = Stopwatch()..start();
    var sumA = 0;
    for (var i = 0; i < iterations; i++) {
      // Simulasi alokasi objek berulang (non-const / tanpa cache)
      final list = List<int>.generate(20, (j) => i + j);
      sumA += list.length;
    }
    swUnoptimized.stop();

    final swOptimized = Stopwatch()..start();
    const cachedList = <int>[
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
    ];
    var sumB = 0;
    for (var i = 0; i < iterations; i++) {
      sumB += cachedList.length;
    }
    swOptimized.stop();

    final baselineUs = swUnoptimized.elapsedMicroseconds;
    final optUs = swOptimized.elapsedMicroseconds == 0
        ? 1
        : swOptimized.elapsedMicroseconds;
    final speedup = (baselineUs / optUs).toStringAsFixed(1);

    ref.read(perfMetricsProvider).recordFrameBuildMs(optUs / 1000.0);
    setState(() {
      _benchmarkSummary =
          'Baseline alokasi ($sumA item): ${(baselineUs / 1000).toStringAsFixed(2)} ms vs '
          'Optimized const ($sumB item): ${(optUs / 1000).toStringAsFixed(3)} ms '
          '(${speedup}x lebih cepat)';
    });
  }

  @override
  Widget build(BuildContext context) {
    final metrics = ref.watch(perfMetricsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Performance Lab',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan snapshot',
            onPressed: _refreshSnapshot,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _MetricCard(
            title: 'ImageCache (PaintingBinding)',
            subtitle: 'Batas memori gambar agar Raster Thread tetap stabil',
            rows: [
              (
                'Entri aktif',
                '${_imageCache.currentSize} / ${_imageCache.maximumSize}',
              ),
              (
                'Memori terpakai',
                '${(_imageCache.currentSizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB / '
                    '${(_imageCache.maximumSizeBytes / (1024 * 1024)).toStringAsFixed(0)} MB',
              ),
              ('Live images', '${_imageCache.liveImageCount}'),
            ],
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: metrics,
            builder: (context, _) {
              return _MetricCard(
                title: 'Jaringan & SWR Cache (Dio)',
                subtitle: 'Stale-While-Revalidate + RetryInterceptor',
                rows: [
                  ('Cache Hits', '${metrics.cacheHits}'),
                  ('Cache Misses', '${metrics.cacheMisses}'),
                  ('Retry Jaringan', '${metrics.networkRetries}'),
                  ('Rebuild NotesPage', '${metrics.countFor('NotesPage')}x'),
                  ('Rebuild NoteTile', '${metrics.countFor('NoteTile')}x'),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _runMicroBenchmark,
            icon: const Icon(Icons.speed_rounded),
            label: const Text('Jalankan Micro-Benchmark (Before vs After)'),
          ),
          if (_benchmarkSummary != null) ...[
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  _benchmarkSummary!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.subtitle,
    required this.rows,
  });

  final String title;
  final String subtitle;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Divider(height: 20),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(label, style: theme.textTheme.bodyMedium),
                    Text(
                      value,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
