import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/usecases/add_note.dart';

import 'support/fakes.dart';

void main() {
  group('AddNote', () {
    test('menyimpan catatan setelah trim judul dan isi', () async {
      final repo = FakeNoteRepository();
      final addNote = AddNote(repo);

      final saved = await addNote(
        title: '  Belanja mingguan  ',
        body: '  Sayur  ',
      );

      expect(saved.title, 'Belanja mingguan');
      expect(saved.body, 'Sayur');
      expect(saved.id, isNotNull);
      expect(repo.stored, hasLength(1));
    });

    test('menolak judul kosong atau hanya spasi', () async {
      final repo = FakeNoteRepository();
      final addNote = AddNote(repo);

      await expectLater(() => addNote(title: '   '), throwsArgumentError);
      expect(repo.stored, isEmpty);
    });
  });
}
