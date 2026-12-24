import 'package:sqflite/sqflite.dart';

import '../local/notes_db.dart';
import '../models/note_model.dart';

/// Kontrak sumber data lokal — memudahkan pengujian repository dengan fake.
abstract interface class NoteLocalDataSource {
  Future<List<NoteModel>> fetchNotes();

  Future<NoteModel?> getNote(int id);

  Future<NoteModel> insertNote(NoteModel note);

  Future<void> deleteNote(int id);
}

/// Implementasi SQLite. Tidak ada widget/provider yang memanggil kelas ini
/// secara langsung; semuanya lewat repository.
class SqfliteNoteLocalDataSource implements NoteLocalDataSource {
  SqfliteNoteLocalDataSource({Future<Database> Function()? openDb})
    : _openDb = openDb ?? openNotesDb;

  final Future<Database> Function() _openDb;

  @override
  Future<List<NoteModel>> fetchNotes() async {
    final db = await _openDb();
    final rows = await db.query('notes', orderBy: 'updated_at DESC, id DESC');
    return rows.map(NoteModel.fromMap).toList();
  }

  @override
  Future<NoteModel?> getNote(int id) async {
    final db = await _openDb();
    final rows = await db.query('notes', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return NoteModel.fromMap(rows.first);
  }

  @override
  Future<NoteModel> insertNote(NoteModel note) async {
    final db = await _openDb();
    final id = await db.insert('notes', note.toMap());
    return NoteModel(
      id: id,
      title: note.title,
      body: note.body,
      updatedAt: note.updatedAt,
    );
  }

  @override
  Future<void> deleteNote(int id) async {
    final db = await _openDb();
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}
