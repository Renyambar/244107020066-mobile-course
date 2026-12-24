import 'package:week11_performance_optimization/features/notes/data/datasources/note_local_data_source.dart';
import 'package:week11_performance_optimization/features/notes/data/models/note_model.dart';
import 'package:week11_performance_optimization/features/notes/domain/entities/note.dart';
import 'package:week11_performance_optimization/features/notes/domain/repositories/note_repository.dart';

/// Repository palsu untuk unit test use case dan widget test.
class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository([List<Note>? initial]) : _notes = [...?initial];

  final List<Note> _notes;
  int _nextId = 100;

  List<Note> get stored => List.unmodifiable(_notes);

  @override
  Future<List<Note>> fetchNotes() async => List.unmodifiable(_notes);

  @override
  Future<Note?> getNote(int id) async {
    for (final note in _notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  @override
  Future<Note> addNote({required String title, required String body}) async {
    final note = Note(
      id: _nextId++,
      title: title,
      body: body,
      updatedAt: DateTime(2026, 10, 18, 10, 30),
    );
    _notes.insert(0, note);
    return note;
  }

  @override
  Future<void> deleteNote(int id) async {
    _notes.removeWhere((note) => note.id == id);
  }
}

/// Sumber data lokal palsu (tanpa SQLite) untuk menguji repository impl.
class FakeNoteLocalDataSource implements NoteLocalDataSource {
  final List<NoteModel> rows = [];
  int _nextId = 1;

  @override
  Future<List<NoteModel>> fetchNotes() async => rows.reversed.toList();

  @override
  Future<NoteModel?> getNote(int id) async {
    for (final row in rows) {
      if (row.id == id) return row;
    }
    return null;
  }

  @override
  Future<NoteModel> insertNote(NoteModel note) async {
    final saved = NoteModel(
      id: _nextId++,
      title: note.title,
      body: note.body,
      updatedAt: note.updatedAt,
    );
    rows.add(saved);
    return saved;
  }

  @override
  Future<void> deleteNote(int id) async {
    rows.removeWhere((row) => row.id == id);
  }
}
