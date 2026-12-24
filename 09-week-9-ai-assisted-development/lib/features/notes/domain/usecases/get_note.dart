import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Mengambil satu catatan berdasarkan id (dipakai halaman detail).
class GetNote {
  const GetNote(this._repository);

  final NoteRepository _repository;

  Future<Note?> call(int id) => _repository.getNote(id);
}
