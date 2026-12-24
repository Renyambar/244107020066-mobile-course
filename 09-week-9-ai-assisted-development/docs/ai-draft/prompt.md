# Prompt mentah yang diberikan ke asisten AI

## Prompt 1 — Generate fitur (formula 5 slot)

```text
Peran: senior Flutter developer yang paham Clean Architecture dan Riverpod 3.

Konteks:
- Proyek: Offline Notes (basis Minggu 5) yang sudah direfaktor ke feature-first
  Clean Architecture: presentation -> domain <- data.
- Fitur: features/notes.
- Entitas domain (murni Dart):
    class Note { final int? id; final String title; final String body; final DateTime updatedAt; }
- Kontrak domain:
    abstract interface class NoteRepository {
      Future<List<Note>> fetchNotes();
      Future<Note?> getNote(int id);
      Future<Note> addNote({required String title, required String body});
      Future<void> deleteNote(int id);
    }
- Lapisan data: NoteModel (extends Note, toMap/fromMap), NoteLocalDataSource
  (sqflite) dan NoteRepositoryImpl. Tabel: notes(id, title, body, updated_at).
- State: flutter_riverpod ^3.4.3 (hasil pub get: 3.5.0), go_router ^18.0.2,
  sqflite ^2.4.4+2, flutter_lints ^6.0.0, Dart 3.13.1.
- UI saat ini: NotesPage menampilkan daftar NoteTile, FAB "Tulis" untuk dialog
  tambah catatan, dan halaman detail /note/:id.

Tugas:
Tambah fitur pencarian judul catatan (real-time saat mengetik) lengkap dengan
empty state ketika tidak ada judul yang cocok.

Batas:
- Jangan ubah skema database dan jangan menambah package baru.
- domain/ tidak boleh mengimpor Flutter, Riverpod, sqflite, atau data/.
- Jangan panggil SQLite langsung dari widget.
- Pencarian hanya mencocokkan judul (bukan isi), tidak peka huruf besar/kecil,
  dan query kosong berarti tampilkan semua catatan.
- Maksimal 80 baris untuk kode fitur inti.

Output:
1. Use case pencarian di domain/usecases/search_notes.dart.
2. Provider Riverpod untuk query dan hasil filter.
3. Widget empty state + integrasi ke NotesPage.
4. Minimal 3 test case (query cocok, tidak cocok, query kosong).
```

## Prompt 2 — AI Prompt Challenge (review sebagai senior dev)

```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation -> domain <- data), Riverpod 3, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.

Kode yang direview:
- lib/features/notes/domain/usecases/search_notes.dart
- lib/features/notes/presentation/providers/notes_providers.dart
- lib/features/notes/presentation/widgets/search_empty_state.dart
- test/search_notes_test.dart, test/notes_page_search_test.dart

Kriteria terima/tolak:
- Terima jika terbukti lewat grep/analyze/test dan tidak melanggar dependency rule.
- Tolak jika menambah kompleksitas tanpa kebutuhan terukur atau melanggar batas layer.
```

Catatan privasi: tidak ada token, API key, password, atau data pribadi yang
ditempel ke prompt; seluruh konteks hanya struktur folder, kontrak, dan versi
package dari `pubspec.yaml`/`pubspec.lock`.
