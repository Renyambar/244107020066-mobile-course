import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/notes/data/models/note_model.dart';
import 'package:week12_testing_quality_assurance/features/notes/data/repositories/note_repository_impl.dart';

import 'support/fakes.dart';

void main() {
  group('NoteRepositoryImpl', () {
    late FakeNoteLocalDataSource local;
    late NoteRepositoryImpl repository;

    setUp(() {
      local = FakeNoteLocalDataSource();
      repository = NoteRepositoryImpl(local);
    });

    test('addNote mengisi id dan menyimpan ke sumber data lokal', () async {
      final saved = await repository.addNote(
        title: 'Rencana praktikum',
        body: 'Bawa laptop',
      );

      expect(saved.id, 1);
      expect(saved.title, 'Rencana praktikum');
      expect(local.rows, hasLength(1));
    });

    test('fetchNotes mengembalikan catatan terbaru lebih dulu', () async {
      await repository.addNote(title: 'Pertama', body: '');
      await repository.addNote(title: 'Kedua', body: '');

      final notes = await repository.fetchNotes();

      expect(notes.map((note) => note.title), ['Kedua', 'Pertama']);
    });

    test('getNote mengembalikan null bila id tidak ada', () async {
      local.rows.add(
        NoteModel(
          id: 5,
          title: 'Ada',
          body: 'Isi',
          updatedAt: DateTime(2026, 10, 18),
        ),
      );

      expect((await repository.getNote(5))?.title, 'Ada');
      expect(await repository.getNote(99), isNull);
    });

    test('deleteNote menghapus baris dengan id yang diminta', () async {
      final saved = await repository.addNote(title: 'Akan dihapus', body: '');
      await repository.addNote(title: 'Tetap ada', body: '');

      await repository.deleteNote(saved.id!);

      final notes = await repository.fetchNotes();
      expect(notes.map((note) => note.title), ['Tetap ada']);
    });
  });
}
