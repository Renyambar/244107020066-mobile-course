import 'dart:async';

import 'package:week12_testing_quality_assurance/features/notes/data/datasources/note_local_data_source.dart';
import 'package:week12_testing_quality_assurance/features/notes/data/models/note_model.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/entities/note.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/repositories/note_repository.dart';

/// Repository palsu untuk unit test use case dan widget test.
/// Mendukung simulasi error dan loading terkendali via [Completer] tanpa
/// `Future.delayed`.
class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository([List<Note>? initial, this.error, this.pendingFetch])
    : _notes = [...?initial];

  final List<Note> _notes;
  Exception? error;
  Completer<void>? pendingFetch;
  int _nextId = 100;

  List<Note> get stored => List.unmodifiable(_notes);

  @override
  Future<List<Note>> fetchNotes() async {
    if (pendingFetch != null) {
      await pendingFetch!.future;
    }
    if (error != null) throw error!;
    return List.unmodifiable(_notes);
  }

  @override
  Future<Note?> getNote(int id) async {
    if (error != null) throw error!;
    for (final note in _notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  @override
  Future<Note> addNote({required String title, required String body}) async {
    if (error != null) throw error!;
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
    if (error != null) throw error!;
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
