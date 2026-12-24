# Review AI vs Keputusan Developer

Dokumen pendukung untuk bagian **AI Prompt Challenge** di
[`ai-log.md`](ai-log.md). Berisi temuan review, bukti, keputusan, dan alasan
teknis.

## Prompt review yang dijalankan

```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation -> domain <- data), Riverpod 3, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.

File yang direview:
- lib/features/notes/domain/usecases/search_notes.dart
- lib/features/notes/presentation/providers/notes_providers.dart
- lib/features/notes/presentation/widgets/search_empty_state.dart
- lib/features/notes/presentation/pages/notes_page.dart
- test/search_notes_test.dart, test/notes_page_search_test.dart
```

## Tiga temuan review

| # | Temuan | Level | Bukti | Keputusan | Alasan teknis |
| --- | --- | --- | --- | --- | --- |
| 1 | Filter awal memakai `note.title.contains(query)` tanpa normalisasi; query berhuruf kecil dan query berisi spasi tidak bekerja | **Blocker** | Test merah: `belanja` expected 2 hasil, actual `[]`; query `   ` expected 4, actual `[]`; `hasActiveQuery('   ')` expected `false`, actual `true` ([`evidence/03-red-test-draft.txt`](evidence/03-red-test-draft.txt)) | **DITERIMA & diperbaiki** | `String.contains` case-sensitive; query harus `trim().toLowerCase()` dan judul dinormalisasi `toLowerCase()`. Setelah perbaikan, 9 test search hijau dan screenshot query `belajar` menemukan `Catatan belajar Flutter` ([`screenshots/02-query-cocok.png`](../screenshots/02-query-cocok.png)) |
| 2 | Controller draft memanggil `repository.searchFuzzy(query)`, memakai `StateProvider` dari import utama Riverpod, dan mengimpor `data/repositories/note_repository_impl.dart` langsung dari presentation | **Blocker** | `flutter analyze`: 3 error (`undefined_function` StateProvider, `undefined_identifier` noteRepositoryProvider, `undefined_method` searchFuzzy) ([`evidence/01-analyze-draft.txt`](evidence/01-analyze-draft.txt)); grep: 1 pemanggilan, 0 definisi `searchFuzzy` ([`evidence/02-grep-searchFuzzy.txt`](evidence/02-grep-searchFuzzy.txt)) | **DITERIMA & diperbaiki** | Draft controller dihapus. State query memakai `NotifierProvider<SearchQueryNotifier, String>`; dependensi dirakit di `lib/app/dependencies.dart`; `presentation/` tidak lagi mengimpor `data/` ([`evidence/07-grep-arsitektur.txt`](evidence/07-grep-arsitektur.txt)) |
| 3 | Pindahkan pencarian ke query SQLite `WHERE title LIKE ?` (atau FTS5) di repository agar penyaringan dilakukan database | **Saran** | Tidak ada kegagalan yang membuktikan kebutuhan ini; ukuran data catatan lokal kecil dan pencarian berjalan tiap ketikan | **DITOLAK** | 1) Satu query SQL per keystroke menambah I/O dan mengikat alur UI ke data layer; 2) melanggar tujuan dependency rule — `domain/` harus bebas SQLite; 3) filter murni `SearchNotes` O(n) untuk puluhan–ratusan catatan, langsung diuji dengan 9 unit test tanpa database; 4) FTS5 butuh migrasi skema dan menambah kompleksitas build web/wasm. Bila kelak data ribuan, query SQL dapat dipertimbangkan ulang sebagai optimasi terukur |

## Keputusan per file

| File | Asal | Keputusan | Catatan |
| --- | --- | --- | --- |
| `lib/features/notes/domain/entities/note.dart` | Basis Minggu 5/7 | **Terima (tulis manual)** | Entitas murni, tanpa import package |
| `lib/features/notes/domain/repositories/note_repository.dart` | Basis | **Terima (tulis manual)** | Kontrak `fetchNotes`, `getNote`, `addNote`, `deleteNote` |
| `lib/features/notes/domain/usecases/get_notes.dart`, `get_note.dart`, `add_note.dart`, `delete_note.dart` | Tulis manual | **Terima** | Use case tipis; `AddNote` memvalidasi judul kosong & trim |
| `lib/features/notes/domain/usecases/search_notes.dart` | Output AI | **Terima + refactor** | Fix `trim().toLowerCase()`; pindah penuh ke domain; 22 baris |
| `lib/features/notes/presentation/controllers/notes_search_controller.dart` | Output AI (draft) | **Tolak + hapus** | API fiktif + `StateProvider` legacy + impor data langsung; diarsipkan di `docs/ai-draft/` |
| `lib/features/notes/presentation/providers/notes_providers.dart` | Output AI | **Terima + refactor** | `StateProvider` → `NotifierProvider`; `visibleNotesProvider` menurunkan hasil filter; provider diambil dari composition root |
| `lib/app/dependencies.dart` | Tulis manual (refactor) | **Terima** | Satu-satunya file yang mengimpor `data/` |
| `lib/features/notes/presentation/widgets/search_empty_state.dart` | Output AI | **Terima** | Empty state + tombol `Hapus pencarian`; diuji widget test |
| `lib/features/notes/presentation/widgets/note_search_bar.dart` | Refactor | **Terima** | `NoteSearchBar` + `SearchResultSummary`; widget kecil, tanpa logika bisnis |
| `lib/features/notes/presentation/widgets/note_form_dialog.dart` | Refactor | **Tulis manual** | Memecah dialog dari `NotesPage`; mengembalikan `NoteDraft` |
| `lib/features/notes/presentation/pages/notes_page.dart` | Output AI + basis | **Terima + refactor** | Hanya UI/aksi; membedakan database kosong vs hasil filter kosong; method logika < 40 baris |
| `test/search_notes_test.dart` | Output AI + manual | **Terima + kembangkan** | 9 test domain murni (termasuk test merah pembukti bug) |
| `test/notes_page_search_test.dart` | Output AI + manual | **Terima + kembangkan** | 4 widget test: filter, empty state + reset, query kosong, database kosong |
| `test/notes_providers_test.dart` | Tulis manual | **Terima** | 6 test provider dengan fake repository |
| `test/note_repository_impl_test.dart` | Tulis manual | **Terima** | 4 test repository dengan fake local data source |
| `test/note_model_test.dart` | Tulis manual | **Terima** | 3 test serialisasi model |
| `test/add_note_test.dart` | Tulis manual | **Terima** | 2 test validasi & trim judul |

## Ringkasan checklist AI Verification

- [x] **1 temuan AI terbukti benar lalu diperbaiki** — temuan #1 (red test) dan
      #2 (`flutter analyze` + grep).
- [x] **1 temuan AI ditolak dengan alasan teknis tertulis** — temuan #3 (SQL
      `LIKE`/FTS ditolak, alasan di tabel).
- [x] **Keputusan tiap file** — terima, terima + refactor, tolak + hapus/tulis
      manual tercatat di atas.
- [x] **Bisa dijelaskan tanpa AI** — ringkasan penjelasan ada di bagian 8
      [`ai-log.md`](ai-log.md).
