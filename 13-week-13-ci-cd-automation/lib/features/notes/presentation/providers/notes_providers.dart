import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/dependencies.dart';
import '../../domain/entities/note.dart';

// ---------------------------------------------------------------------------
// State daftar catatan
// ---------------------------------------------------------------------------

class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() => ref.watch(getNotesProvider)();

  Future<void> addNote({required String title, String body = ''}) async {
    await ref.read(addNoteProvider)(title: title, body: body);
    ref.invalidateSelf(asReload: true);
  }

  Future<void> deleteNote(int id) async {
    await ref.read(deleteNoteProvider)(id);
    ref.invalidateSelf(asReload: true);
  }
}

final notesProvider = AsyncNotifierProvider<NotesNotifier, List<Note>>(
  NotesNotifier.new,
  // Retry otomatis dimatikan agar error tampil final dan mudah diuji.
  retry: (retryCount, error) => null,
);

// ---------------------------------------------------------------------------
// State query pencarian
// ---------------------------------------------------------------------------

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;

  void clear() => state = '';
}

final searchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

/// Daftar catatan yang sudah disaring oleh use case domain murni.
///
/// State query tetap berada di presentation; aturan filter tetap di domain.
final visibleNotesProvider = Provider<AsyncValue<List<Note>>>((ref) {
  final notes = ref.watch(notesProvider);
  final query = ref.watch(searchQueryProvider);
  final search = ref.watch(searchNotesProvider);
  return notes.whenData((list) => search(list, query));
});

/// Catatan untuk halaman detail `/note/:id`, dibaca ulang dari repository.
final noteDetailProvider = FutureProvider.autoDispose.family<Note?, int>((
  ref,
  id,
) {
  return ref.watch(getNoteProvider)(id);
});
