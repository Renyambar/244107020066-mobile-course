import 'package:flutter_riverpod/flutter_riverpod.dart';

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
