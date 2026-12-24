import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:week15_secure_mobile_development/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'alur utama: validasi kosong, tambah catatan, cari, buka detail, lalu hapus',
    (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // 1. Buka dialog tambah catatan
      await tester.tap(find.byKey(const Key('add-note-button')));
      await tester.pumpAndSettle();

      // 2. Uji validasi judul kosong (tidak boleh tersimpan)
      await tester.tap(find.byKey(const Key('save-note-button')));
      await tester.pumpAndSettle();
      expect(find.text('Judul catatan tidak boleh kosong'), findsOneWidget);

      // 3. Isi catatan valid dan simpan
      const noteTitle = 'Integrasi QA Minggu 12';
      const noteBody =
          'Verifikasi alur end-to-end dari UI hingga SQLite lokal.';
      await tester.enterText(
        find.byKey(const Key('note-title-field')),
        noteTitle,
      );
      await tester.enterText(
        find.byKey(const Key('note-body-field')),
        noteBody,
      );
      await tester.tap(find.byKey(const Key('save-note-button')));
      await tester.pumpAndSettle();

      expect(find.text(noteTitle), findsOneWidget);

      // 4. Cari catatan menggunakan search bar
      await tester.enterText(
        find.byKey(const Key('search-field')),
        'Integrasi QA',
      );
      await tester.pumpAndSettle();
      expect(find.text(noteTitle), findsOneWidget);

      // 5. Buka halaman detail catatan
      await tester.tap(find.text(noteTitle));
      await tester.pumpAndSettle();
      expect(find.text('Detail Catatan'), findsOneWidget);
      expect(find.text(noteBody), findsOneWidget);

      // 6. Hapus catatan agar state bersih setelah test
      await tester.tap(find.byTooltip('Hapus catatan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      // Bersihkan query pencarian
      final clearBtn = find.byKey(const Key('clear-search-field'));
      if (clearBtn.evaluate().isNotEmpty) {
        await tester.tap(clearBtn);
        await tester.pumpAndSettle();
      }

      expect(find.text(noteTitle), findsNothing);
    },
  );
}
