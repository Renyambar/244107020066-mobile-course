import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Menambah catatan baru setelah memvalidasi judul di lapisan domain.
class AddNote {
  const AddNote(this._repository);

  final NoteRepository _repository;

  Future<Note> call({required String title, String body = ''}) {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw ArgumentError('Judul catatan tidak boleh kosong');
    }
    return _repository.addNote(title: cleanTitle, body: body.trim());
  }
}
