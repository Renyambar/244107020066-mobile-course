import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:week11_performance_optimization/app/dependencies.dart';
import 'package:week11_performance_optimization/core/network/dio_client.dart';
import 'package:week11_performance_optimization/core/performance/image_cache_config.dart';
import 'package:week11_performance_optimization/core/performance/perf_metrics.dart';
import 'package:week11_performance_optimization/features/gallery/data/gallery_repository.dart';
import 'package:week11_performance_optimization/features/gallery/presentation/pages/gallery_page.dart';
import 'package:week11_performance_optimization/features/notes/domain/entities/note.dart';
import 'package:week11_performance_optimization/features/notes/presentation/pages/notes_page.dart';
import 'package:week11_performance_optimization/features/performance/presentation/pages/perf_lab_page.dart';
import 'support/fakes.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Week 11 Performance Optimizations', () {
    testWidgets('configureImageCache membatasi jumlah dan memori ImageCache', (
      tester,
    ) async {
      configureImageCache(maxEntries: 80, maxBytes: 32 << 20);
      final snap = ImageCacheSnapshot.capture();
      expect(snap.maximumSize, 80);
      expect(snap.maximumSizeBytes, 32 << 20);
    });

    test('Dio RetryInterceptor melakukan retry pada 500 lalu berhasil', () async {
      var attempts = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
      dio.httpClientAdapter = _FakeHttpAdapter((options) async {
        attempts++;
        if (attempts < 3) {
          return ResponseBody.fromString('error', 500);
        }
        return ResponseBody.fromString(
          jsonEncode([
            {'id': 1, 'title': 'Ok', 'body': 'Body'}
          ]),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      dio.interceptors.add(
        RetryInterceptor(
          dio: dio,
          retries: 3,
          retryDelays: const [Duration.zero, Duration.zero, Duration.zero],
          delayFn: (_) async {},
        ),
      );

      final res = await dio.get<List<dynamic>>('/posts');
      expect(attempts, 3);
      expect(res.data, hasLength(1));
    });

    test(
      'GalleryRepository menerapkan Stale-While-Revalidate dan melacak cache hit/miss',
      () async {
        var networkCalls = 0;
        final dio = createOptimizedDio(
          retryDelays: const [Duration.zero],
          adapter: _FakeHttpAdapter((options) async {
            networkCalls++;
            return ResponseBody.fromString(
              jsonEncode([
                {
                  'id': 1,
                  'title': 'Catatan Ringkas',
                  'body': 'Isi referensi',
                }
              ]),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }),
        );
        final cacheStore = SwrCacheStore();
        final metrics = PerfMetricsTracker();
        final repo = GalleryRepository(
          dio: dio,
          cacheStore: cacheStore,
          metrics: metrics,
        );

        final first = await repo.fetchPage(1);
        expect(first.fromCache, isFalse);
        expect(metrics.cacheMisses, 1);
        expect(networkCalls, 1);

        final second = await repo.fetchPage(1);
        expect(second.fromCache, isTrue);
        expect(metrics.cacheHits, 1);
        expect(second.items.first.title, 'Catatan Ringkas');
      },
    );

    testWidgets('NotesPage membatasi render awal dengan pagination (15 item)', (
      tester,
    ) async {
      final seeded = List<Note>.generate(
        30,
        (i) => Note(
          id: i + 1,
          title: 'Catatan #${i + 1}',
          body: 'Isi catatan ke-${i + 1}',
          updatedAt: DateTime(2026, 10, 1, 8, i),
        ),
      );
      final fakeRepo = FakeNoteRepository(seeded);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [noteRepositoryProvider.overrideWithValue(fakeRepo)],
          child: const MaterialApp(home: NotesPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Hanya 15 item awal yang dimuat sebelum scroll ke bawah.
      expect(find.text('Catatan #1'), findsOneWidget);
      expect(find.text('Catatan #30'), findsNothing);
    });

    testWidgets('GalleryPage menampilkan daftar referensi dan badge status', (
      tester,
    ) async {
      final dio = createOptimizedDio(
        retryDelays: const [Duration.zero],
        adapter: _FakeHttpAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode([
              {'id': 1, 'title': 'Optimasi Render', 'body': 'Gunakan const'},
              {'id': 2, 'title': 'Optimasi Memori', 'body': 'Dispose controller'},
            ]),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }),
      );
      final cacheStore = SwrCacheStore();
      final metrics = PerfMetricsTracker();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            galleryRepositoryProvider.overrideWithValue(
              GalleryRepository(
                dio: dio,
                cacheStore: cacheStore,
                metrics: metrics,
                maxPages: 1,
              ),
            ),
          ],
          child: const MaterialApp(home: GalleryPage()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Referensi Belajar'), findsOneWidget);
      expect(find.text('Optimasi Render'), findsOneWidget);
      expect(find.text('NETWORK'), findsOneWidget);
    });

    testWidgets('PerfLabPage menampilkan metrik dan menjalankan benchmark', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: PerfLabPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Performance Lab'), findsOneWidget);
      await tester.tap(
        find.text('Jalankan Micro-Benchmark (Before vs After)'),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('lebih cepat'), findsOneWidget);
    });
  });
}
