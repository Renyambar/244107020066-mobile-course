import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:week12_testing_quality_assurance/app/dependencies.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/entities/note.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/usecases/add_note.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/usecases/delete_note.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/usecases/get_note.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/usecases/get_notes.dart';
import 'package:week12_testing_quality_assurance/features/notes/presentation/pages/note_detail_page.dart';
import 'package:week12_testing_quality_assurance/features/notes/presentation/pages/notes_page.dart';
import 'package:week12_testing_quality_assurance/features/notes/presentation/widgets/note_form_dialog.dart';

import 'support/fakes.dart';

Note _sampleNote(int id, String title, [String body = 'Isi catatan']) {
  return Note(
    id: id,
    title: title,
    body: body,
    updatedAt: DateTime(2026, 11, 10, 9, 0),
  );
}

Widget _buildNotesApp(FakeNoteRepository repo) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const NotesPage()),
      GoRoute(
        path: '/note/:id',
        builder: (_, state) => NoteDetailPage(
          id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [noteRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  group('Unit Test — Use Case Catatan & Fake Repository', () {
    test('GetNotes meneruskan daftar catatan dari fake repository', () async {
      // Arrange
      final repo = FakeNoteRepository([
        _sampleNote(1, 'Belajar Flutter Testing'),
        _sampleNote(2, 'Susun Widget Test'),
      ]);
      final getNotes = GetNotes(repo);

      // Act
      final result = await getNotes();

      // Assert
      expect(result.length, 2);
      expect(result.first.title, 'Belajar Flutter Testing');
    });

    test('GetNotes mengembalikan list kosong saat belum ada data', () async {
      final repo = FakeNoteRepository();
      final getNotes = GetNotes(repo);

      final result = await getNotes();

      expect(result, isEmpty);
    });

    test('GetNotes meneruskan exception saat repository gagal (tidak jadi list kosong)', () async {
      final repo = FakeNoteRepository([
        _sampleNote(1, 'Catatan'),
      ], Exception('SQLite corrupt'));
      final getNotes = GetNotes(repo);

      await expectLater(getNotes(), throwsException);
    });

    test('AddNote menolak judul hanya spasi/tab/newline dan tidak menyentuh repository', () async {
      final repo = FakeNoteRepository();
      final addNote = AddNote(repo);

      await expectLater(
        () => addNote(title: '  \t\n  ', body: 'isi'),
        throwsArgumentError,
      );
      expect(repo.stored, isEmpty);
    });

    test('GetNote mengembalikan null bila ID tidak ditemukan dan DeleteNote menghapus item', () async {
      final repo = FakeNoteRepository([_sampleNote(10, 'Rencana UAS')]);
      final getNote = GetNote(repo);
      final deleteNote = DeleteNote(repo);

      expect(await getNote(999), isNull);
      expect((await getNote(10))?.title, 'Rencana UAS');

      await deleteNote(10);
      expect(await getNote(10), isNull);
    });
  });

  group('Widget Test — Validasi Form & Regresi NoteFormDialog', () {
    testWidgets(
      'menampilkan error validasi saat judul kosong atau hanya spasi (regresi)',
      (tester) async {
        NoteDraft? result;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () async {
                    result = await NoteFormDialog.show(context);
                  },
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka'));
        await tester.pumpAndSettle();

        // Tekan simpan tanpa mengisi judul
        await tester.tap(find.byKey(const Key('save-note-button')));
        await tester.pump();

        expect(find.text('Judul catatan tidak boleh kosong'), findsOneWidget);
        expect(result, isNull);

        // Isi spasi saja lalu tekan simpan lagi
        await tester.enterText(
          find.byKey(const Key('note-title-field')),
          '   ',
        );
        await tester.tap(find.byKey(const Key('save-note-button')));
        await tester.pump();

        expect(find.text('Judul catatan tidak boleh kosong'), findsOneWidget);
      },
    );

    testWidgets('mengembalikan NoteDraft ter-trim saat input valid', (
      tester,
    ) async {
      NoteDraft? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () async {
                  result = await NoteFormDialog.show(context);
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('note-title-field')),
        '  Ringkasan Modul 12  ',
      );
      await tester.enterText(
        find.byKey(const Key('note-body-field')),
        '  Unit, Widget, Integration  ',
      );
      await tester.tap(find.byKey(const Key('save-note-button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.title, 'Ringkasan Modul 12');
      expect(result!.body, 'Unit, Widget, Integration');
    });
  });

  group(
    'Widget Test — State Loading, Kosong, Error, & Interaksi NotesPage',
    () {
      testWidgets(
        'menampilkan indikator loading terkendali (Completer) lalu daftar catatan',
        (tester) async {
          final completer = Completer<void>();
          final repo = FakeNoteRepository(
            [_sampleNote(1, 'Catatan Pertama')],
            null,
            completer,
          );

          await tester.pumpWidget(_buildNotesApp(repo));
          await tester.pump();

          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          expect(find.text('Membaca catatan…'), findsOneWidget);

          completer.complete();
          await tester.pumpAndSettle();

          expect(find.text('Catatan Pertama'), findsOneWidget);
        },
      );

      testWidgets('menampilkan empty state saat belum ada catatan', (
        tester,
      ) async {
        final repo = FakeNoteRepository();

        await tester.pumpWidget(_buildNotesApp(repo));
        await tester.pumpAndSettle();

        expect(find.text('Belum ada catatan'), findsOneWidget);
      });

      testWidgets(
        'menampilkan pesan error saat repository gagal dan tombol Coba lagi memulihkan daftar',
        (tester) async {
          final repo = FakeNoteRepository([
            _sampleNote(1, 'Catatan Pulih'),
          ], Exception('Gagal baca database'));

          await tester.pumpWidget(_buildNotesApp(repo));
          await tester.pumpAndSettle();

          expect(find.text('Gagal membaca catatan lokal.'), findsOneWidget);
          expect(find.textContaining('Gagal baca database'), findsOneWidget);

          // Pulihkan repository lalu tekan Coba lagi
          repo.error = null;
          await tester.tap(find.text('Coba lagi'));
          await tester.pumpAndSettle();

          expect(find.text('Catatan Pulih'), findsOneWidget);
        },
      );

      testWidgets(
        'alur tambah catatan, buka detail, dan hapus catatan di NotesPage',
        (tester) async {
          final repo = FakeNoteRepository();

          await tester.pumpWidget(_buildNotesApp(repo));
          await tester.pumpAndSettle();

          // Tambah catatan lewat FAB + dialog
          await tester.tap(find.byKey(const Key('add-note-button')));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const Key('note-title-field')),
            'Tugas Akhir QA',
          );
          await tester.enterText(
            find.byKey(const Key('note-body-field')),
            'Lengkapi coverage dan README.',
          );
          await tester.tap(find.byKey(const Key('save-note-button')));
          await tester.pumpAndSettle();

          expect(find.text('Tugas Akhir QA'), findsOneWidget);

          // Buka halaman detail
          await tester.tap(find.text('Tugas Akhir QA'));
          await tester.pumpAndSettle();

          expect(find.text('Detail Catatan'), findsOneWidget);
          expect(find.text('Lengkapi coverage dan README.'), findsOneWidget);

          // Hapus dari halaman detail
          await tester.tap(find.byTooltip('Hapus catatan'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Hapus'));
          await tester.pumpAndSettle();

          expect(find.text('Belum ada catatan'), findsOneWidget);
        },
      );
    },
  );
}
