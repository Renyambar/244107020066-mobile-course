import '../entities/note.dart';

/// Kontrak data untuk fitur catatan. Lapisan domain tidak peduli apakah
/// implementasinya SQLite, REST, atau in-memory.
abstract interface class NoteRepository {
  Future<List<Note>> fetchNotes();

  Future<Note?> getNote(int id);

  Future<Note> addNote({required String title, required String body});

  Future<void> deleteNote(int id);
}
