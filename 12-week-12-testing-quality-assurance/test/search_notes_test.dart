import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/entities/note.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/usecases/search_notes.dart';

void main() {
  const search = SearchNotes();

  final notes = [
    Note(
      id: 1,
      title: 'Belanja mingguan',
      body: 'Sayur, buah, dan susu',
      updatedAt: DateTime(2026, 10, 1),
    ),
    Note(
      id: 2,
      title: 'Catatan belajar Flutter',
      body: 'Bukan judul: belanja bulanan',
      updatedAt: DateTime(2026, 10, 2),
    ),
    Note(
      id: 3,
      title: 'BELANJA akhir bulan',
      body: 'Air minum dan beras',
      updatedAt: DateTime(2026, 10, 3),
    ),
    Note(
      id: 4,
      title: 'Ide proyek akhir',
      body: 'Aplikasi catatan dengan pencarian judul',
      updatedAt: DateTime(2026, 10, 4),
    ),
  ];

  group('SearchNotes (use case domain murni)', () {
    test('mengembalikan semua catatan saat query kosong', () {
      expect(search(notes, ''), hasLength(4));
    });

    test('query yang hanya berisi spasi dianggap kosong', () {
      expect(search(notes, '   '), hasLength(4));
    });

    test('filter judul mengabaikan huruf besar/kecil', () {
      expect(search(notes, 'belanja'), hasLength(2));
    });

    test('query kapital dan spasi tepi tetap menemukan judul', () {
      final result = search(notes, '  FLUTTER ');
      expect(result, hasLength(1));
      expect(result.single.title, 'Catatan belajar Flutter');
    });

    test('hanya mencocokkan judul, bukan isi catatan', () {
      expect(search(notes, 'bukan judul'), isEmpty);
    });

    test('query yang tidak cocok mengembalikan daftar kosong', () {
      expect(search(notes, 'zzz-tak-ada'), isEmpty);
    });

    test('urutan catatan asli dipertahankan', () {
      final result = search(notes, 'belanja');
      expect(result.map((note) => note.id), [1, 3]);
    });

    test('daftar masukan tidak dimutasi', () {
      final snapshot = List<Note>.from(notes);
      search(notes, 'belanja');
      search(notes, '');
      expect(notes, snapshot);
    });

    test('hasActiveQuery false untuk query kosong/spasi', () {
      expect(search.hasActiveQuery(''), isFalse);
      expect(search.hasActiveQuery('   '), isFalse);
      expect(search.hasActiveQuery('flutter'), isTrue);
    });
  });
}
