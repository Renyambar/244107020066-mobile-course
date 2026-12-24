import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/app/dependencies.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/entities/note.dart';
import 'package:week12_testing_quality_assurance/features/notes/presentation/providers/notes_providers.dart';

import 'support/fakes.dart';

void main() {
  late FakeNoteRepository repo;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [noteRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    repo = FakeNoteRepository([
      Note(
        id: 1,
        title: 'Belanja mingguan',
        body: 'Sayur dan buah',
        updatedAt: DateTime(2026, 10, 1),
      ),
      Note(
        id: 2,
        title: 'Catatan belajar Flutter',
        body: 'Riverpod dan Clean Architecture',
        updatedAt: DateTime(2026, 10, 2),
      ),
      Note(
        id: 3,
        title: 'Ide proyek akhir',
        body: 'Aplikasi catatan',
        updatedAt: DateTime(2026, 10, 3),
      ),
    ]);
  });

  test('notesProvider membaca seluruh catatan dari repository', () async {
    final container = makeContainer();

    final notes = await container.read(notesProvider.future);

    expect(notes, hasLength(3));
    expect(container.read(visibleNotesProvider).value, hasLength(3));
  });

  test(
    'visibleNotesProvider menyaring berdasarkan query secara case-insensitive',
    () async {
      final container = makeContainer();
      await container.read(notesProvider.future);

      container.read(searchQueryProvider.notifier).setQuery('BELAJAR');

      final visible = container.read(visibleNotesProvider).value;
      expect(visible, hasLength(1));
      expect(visible!.single.title, 'Catatan belajar Flutter');

      container.read(searchQueryProvider.notifier).clear();
      expect(container.read(visibleNotesProvider).value, hasLength(3));
    },
  );

  test('visibleNotesProvider kosong bila query tidak cocok', () async {
    final container = makeContainer();
    await container.read(notesProvider.future);

    container.read(searchQueryProvider.notifier).setQuery('zzz-tak-ada');

    expect(container.read(visibleNotesProvider).value, isEmpty);
  });

  test(
    'addNote lewat notifier memvalidasi judul dan menyegarkan daftar',
    () async {
      final container = makeContainer();
      await container.read(notesProvider.future);

      await container
          .read(notesProvider.notifier)
          .addNote(title: '  Catatan baru  ', body: '  Isi baru  ');
      final notes = await container.read(notesProvider.future);

      expect(notes.first.title, 'Catatan baru');
      expect(notes.first.body, 'Isi baru');
      expect(notes, hasLength(4));
    },
  );

  test('deleteNote lewat notifier menghapus catatan dari daftar', () async {
    final container = makeContainer();
    await container.read(notesProvider.future);

    await container.read(notesProvider.notifier).deleteNote(2);
    final notes = await container.read(notesProvider.future);

    expect(notes.map((note) => note.id), isNot(contains(2)));
    expect(notes, hasLength(2));
  });

  test('noteDetailProvider membaca satu catatan berdasarkan id', () async {
    final container = makeContainer();

    final note = await container.read(noteDetailProvider(2).future);

    expect(note?.title, 'Catatan belajar Flutter');
    expect(await container.read(noteDetailProvider(99).future), isNull);
  });
}
