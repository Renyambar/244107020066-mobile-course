import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week15_secure_mobile_development/app/dependencies.dart';
import 'package:week15_secure_mobile_development/features/notes/domain/entities/note.dart';
import 'package:week15_secure_mobile_development/features/notes/presentation/pages/notes_page.dart';

import 'support/fakes.dart';

void main() {
  Future<void> pumpNotesPage(
    WidgetTester tester,
    FakeNoteRepository repo,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [noteRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: NotesPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  FakeNoteRepository seededRepo() {
    return FakeNoteRepository([
      Note(
        id: 1,
        title: 'Belanja mingguan',
        body: 'Sayur dan buah',
        updatedAt: DateTime(2026, 10, 1),
      ),
      Note(
        id: 2,
        title: 'Catatan belajar Flutter',
        body: 'Riverpod',
        updatedAt: DateTime(2026, 10, 2),
      ),
      Note(
        id: 3,
        title: 'BELANJA akhir bulan',
        body: 'Beras dan air minum',
        updatedAt: DateTime(2026, 10, 3),
      ),
    ]);
  }

  testWidgets('pencarian menyaring daftar dan menampilkan info jumlah', (
    tester,
  ) async {
    await pumpNotesPage(tester, seededRepo());

    expect(find.text('Belanja mingguan'), findsOneWidget);
    expect(find.text('Catatan belajar Flutter'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search-field')), 'belanja');
    await tester.pumpAndSettle();

    expect(find.text('Belanja mingguan'), findsOneWidget);
    expect(find.text('BELANJA akhir bulan'), findsOneWidget);
    expect(find.text('Catatan belajar Flutter'), findsNothing);
    expect(find.textContaining('2 dari 3 catatan cocok'), findsOneWidget);
  });

  testWidgets(
    'query tidak cocok menampilkan empty state dan tombol reset mengembalikan daftar',
    (tester) async {
      await pumpNotesPage(tester, seededRepo());

      await tester.enterText(
        find.byKey(const Key('search-field')),
        'zzz-tak-ada',
      );
      await tester.pumpAndSettle();

      expect(find.text('Catatan tidak ditemukan'), findsOneWidget);
      expect(find.textContaining('zzz-tak-ada'), findsWidgets);
      expect(find.text('Hapus pencarian'), findsOneWidget);
      expect(find.text('Belanja mingguan'), findsNothing);

      await tester.tap(find.byKey(const Key('reset-search-button')));
      await tester.pumpAndSettle();

      expect(find.text('Catatan tidak ditemukan'), findsNothing);
      expect(find.text('Belanja mingguan'), findsOneWidget);
      expect(find.text('Catatan belajar Flutter'), findsOneWidget);

      final field = tester.widget<TextField>(
        find.byKey(const Key('search-field')),
      );
      expect(field.controller!.text, isEmpty);
    },
  );

  testWidgets('query kosong menampilkan seluruh catatan', (tester) async {
    await pumpNotesPage(tester, seededRepo());

    expect(find.text('Belanja mingguan'), findsOneWidget);
    expect(find.text('Catatan belajar Flutter'), findsOneWidget);
    expect(find.text('BELANJA akhir bulan'), findsOneWidget);
    expect(find.textContaining('catatan cocok'), findsNothing);
  });

  testWidgets('database kosong menampilkan state belum ada catatan', (
    tester,
  ) async {
    await pumpNotesPage(tester, FakeNoteRepository());

    expect(find.text('Belum ada catatan'), findsOneWidget);
    expect(find.text('Catatan tidak ditemukan'), findsNothing);
  });
}
