import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../datasources/note_local_data_source.dart';
import '../models/note_model.dart';

/// Implementasi kontrak [NoteRepository] di atas sumber data lokal.
class NoteRepositoryImpl implements NoteRepository {
  const NoteRepositoryImpl(this._local);

  final NoteLocalDataSource _local;

  @override
  Future<List<Note>> fetchNotes() => _local.fetchNotes();

  @override
  Future<Note?> getNote(int id) => _local.getNote(id);

  @override
  Future<Note> addNote({required String title, required String body}) {
    final note = NoteModel(title: title, body: body, updatedAt: DateTime.now());
    return _local.insertNote(note);
  }

  @override
  Future<void> deleteNote(int id) => _local.deleteNote(id);
}
