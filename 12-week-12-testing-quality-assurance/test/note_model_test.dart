import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/notes/data/models/note_model.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/entities/note.dart';

void main() {
  group('NoteModel', () {
    test('toMap lalu fromMap menghasilkan data yang sama', () {
      final model = NoteModel(
        id: 7,
        title: 'Resep nasi goreng',
        body: 'Telur, kecap, cabai',
        updatedAt: DateTime(2026, 10, 18, 9, 15),
      );

      final roundTrip = NoteModel.fromMap(model.toMap());

      expect(roundTrip.id, 7);
      expect(roundTrip.title, 'Resep nasi goreng');
      expect(roundTrip.body, 'Telur, kecap, cabai');
      expect(roundTrip.updatedAt, DateTime(2026, 10, 18, 9, 15));
    });

    test('fromMap aman untuk kolom null', () {
      final model = NoteModel.fromMap({
        'id': null,
        'title': null,
        'body': null,
        'updated_at': 'bukan-tanggal',
      });

      expect(model.id, isNull);
      expect(model.title, isEmpty);
      expect(model.body, isEmpty);
      expect(model.updatedAt, DateTime.fromMillisecondsSinceEpoch(0));
    });

    test('fromEntity menyalin seluruh field entitas', () {
      final entity = Note(
        id: 3,
        title: 'Ide proyek akhir',
        body: 'Pencarian judul',
        updatedAt: DateTime(2026, 10, 20),
      );

      final model = NoteModel.fromEntity(entity);

      expect(model, entity);
    });
  });
}
