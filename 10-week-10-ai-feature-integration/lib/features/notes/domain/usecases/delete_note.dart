import '../repositories/note_repository.dart';

/// Menghapus catatan berdasarkan id.
class DeleteNote {
  const DeleteNote(this._repository);

  final NoteRepository _repository;

  Future<void> call(int id) => _repository.deleteNote(id);
}
