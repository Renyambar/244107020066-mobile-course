import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/dio_client.dart';
import '../core/performance/perf_metrics.dart';
import '../features/gallery/data/gallery_repository.dart';
import '../features/notes/data/datasources/note_local_data_source.dart';
import '../features/notes/data/repositories/note_repository_impl.dart';
import '../features/notes/domain/repositories/note_repository.dart';
import '../features/notes/domain/usecases/add_note.dart';
import '../features/notes/domain/usecases/delete_note.dart';
import '../features/notes/domain/usecases/get_note.dart';
import '../features/notes/domain/usecases/get_notes.dart';
import '../features/notes/domain/usecases/search_notes.dart';

/// Composition root aplikasi: satu-satunya tempat yang boleh merakit
/// implementasi data (`data/`) dengan kontrak & use case (`domain/`).
/// Lapisan presentation hanya mengimpor provider dari file ini.

final noteLocalDataSourceProvider = Provider<NoteLocalDataSource>((ref) {
  return SqfliteNoteLocalDataSource();
});

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl(ref.watch(noteLocalDataSourceProvider));
});

final getNotesProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});

final getNoteProvider = Provider<GetNote>((ref) {
  return GetNote(ref.watch(noteRepositoryProvider));
});

final addNoteProvider = Provider<AddNote>((ref) {
  return AddNote(ref.watch(noteRepositoryProvider));
});

final deleteNoteProvider = Provider<DeleteNote>((ref) {
  return DeleteNote(ref.watch(noteRepositoryProvider));
});

final searchNotesProvider = Provider<SearchNotes>((ref) {
  return const SearchNotes();
});

final perfMetricsProvider = Provider<PerfMetricsTracker>((ref) {
  final tracker = PerfMetricsTracker();
  ref.onDispose(tracker.dispose);
  return tracker;
});

final swrCacheStoreProvider = Provider<SwrCacheStore>((ref) {
  return SwrCacheStore();
});

final dioProvider = Provider<Dio>((ref) {
  final metrics = ref.watch(perfMetricsProvider);
  final dio = createOptimizedDio(
    onRetry: (_, _) => metrics.recordRetry(),
  );
  ref.onDispose(dio.close);
  return dio;
});

final galleryRepositoryProvider = Provider<GalleryRepository>((ref) {
  return GalleryRepository(
    dio: ref.watch(dioProvider),
    cacheStore: ref.watch(swrCacheStoreProvider),
    metrics: ref.watch(perfMetricsProvider),
  );
});
