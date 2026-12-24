# Minggu 12: Testing & Quality Assurance


## Identitas Mahasiswa

| | |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata Kuliah** | Pemrograman Mobile |
| **Lingkungan** | Flutter 3.47.1 · Dart 3.13.1 |

## Tujuan Pembelajaran

- Menentukan jenis pengujian yang tepat (unit, widget, atau integrasi) sesuai tanggung jawab kode.
- Menulis unit test berbasis perilaku dengan pola **Arrange, Act, Assert (AAA)** beserta kasus tepi (*edge cases*).
- Memisahkan kontrak sumber data dan mengganti dependensi nyata dengan *fake repository* (`FakeNoteRepository`) untuk menguji skenario sukses, kosong, maupun gagal secara deterministik.
- Menguji tampilan, state (*loading*, kosong, *error*, validasi), dan interaksi UI menggunakan `Key`, `enterText`, `tap`, `pump`, dan `pumpAndSettle`.
- Menyusun *integration test* end-to-end dan mengevaluasi hasil `flutter test --coverage` sebagai petunjuk kualitas.

---

## Pemetaan Langkah Codelab pada Aplikasi Catatan Saya

| Langkah Modul | Penerapan pada Proyek |
| --- | --- |
| **1. Strategi Pengujian** | Unit test untuk use case domain (`AddNote`, `GetNotes`, `GetNote`, `DeleteNote`, `SearchNotes`, `SendAiMessage`); widget test untuk `NoteFormDialog`, `NotesPage`, `ChatScreen`, `GalleryPage`, dan `PerfLabPage`; integration test untuk alur catatan end-to-end. |
| **2. Unit Test & Kasus Tepi** | Pengujian input kosong, spasi/tab/newline, trim otomatis, pencarian case-insensitive, dan penerusan error pada `test/week12_notes_qa_test.dart`, `test/add_note_test.dart`, dan `test/search_notes_test.dart`. |
| **3. Kode Asinkron & Fake Repository** | `FakeNoteRepository` di `test/support/fakes.dart` diperluas dengan parameter `error` dan `pendingFetch` (`Completer<void>`) sehingga state *loading* dan kegagalan database dapat diuji tanpa `Future.delayed` maupun SQLite nyata. |
| **4. Pengujian Widget** | Penggunaan `Key('add-note-button')`, `Key('note-title-field')`, `Key('note-body-field')`, `Key('save-note-button')`, `Key('search-field')`, dan `Key('clear-search-field')` pada `NoteFormDialog` dan `NotesPage`. |
| **5. Pengujian Integrasi & Regresi** | `integration_test/app_test.dart` menguji alur penuh dari buka aplikasi, validasi form kosong, tambah catatan, pencarian, buka detail, hingga hapus catatan. Bug validasi diam-diam pada `NoteFormDialog` diperbaiki bersama test regresinya. |
| **6. Test Suite Fitur Utama** | Total **161 test** (150 test regresi Minggu 9–11 + 11 test QA baru Minggu 12) berjalan serentak dan lulus seluruhnya. |
| **7. Cakupan & Refleksi** | `flutter test --coverage` menghasilkan `coverage/lcov.info` dengan cakupan total **85.8% (1795/2091 baris)**. |

---

## Skenario Pengujian Utama (Minggu 12)

Selain 150 test regresi dari Minggu 9–11, ditambahkan 11 skenario QA terfokus pada `test/week12_notes_qa_test.dart` dan 1 alur integration test pada `integration_test/app_test.dart`:

| # | Skenario | Jenis | Kategori | Berkas |
| --- | --- | --- | --- | --- |
| 1 | `GetNotes` meneruskan daftar catatan dari `FakeNoteRepository` | Unit | Sukses | `week12_notes_qa_test.dart` |
| 2 | `GetNotes` mengembalikan list kosong saat belum ada data | Unit | Data kosong | `week12_notes_qa_test.dart` |
| 3 | `GetNotes` meneruskan exception saat repository gagal (tidak menjadi list kosong) | Unit | Gagal | `week12_notes_qa_test.dart` |
| 4 | `AddNote` menolak judul berisi spasi/tab/newline tanpa menyentuh repository | Unit | Edge case | `week12_notes_qa_test.dart` |
| 5 | `GetNote` mengembalikan `null` untuk ID asing & `DeleteNote` menghapus item | Unit | Edge case / Sukses | `week12_notes_qa_test.dart` |
| 6 | `NoteFormDialog` menampilkan `"Judul catatan tidak boleh kosong"` saat judul kosong/spasi | Widget | Regresi / Invalid | `week12_notes_qa_test.dart` |
| 7 | `NoteFormDialog` mengembalikan `NoteDraft` yang sudah di-trim saat valid | Widget | Sukses | `week12_notes_qa_test.dart` |
| 8 | `NotesPage` menampilkan indikator loading terkendali (`Completer`) lalu daftar catatan | Widget | Loading | `week12_notes_qa_test.dart` |
| 9 | `NotesPage` menampilkan empty state `"Belum ada catatan"` saat daftar kosong | Widget | Data kosong | `week12_notes_qa_test.dart` |
| 10 | `NotesPage` menampilkan pesan error dan tombol `"Coba lagi"` memulihkan daftar | Widget | Gagal + Pulih | `week12_notes_qa_test.dart` |
| 11 | Alur tambah catatan lewat dialog, buka detail catatan, lalu hapus catatan | Widget | Interaksi UI | `week12_notes_qa_test.dart` |
| 12 | Buka aplikasi → validasi kosong → tambah catatan → cari → detail → hapus | Integration | Alur utama | `integration_test/app_test.dart` |

---

## Bukti Perbaikan Bug & Regresi (`NoteFormDialog`)

Saat menyusun skenario *edge case* pada form tambah catatan (`lib/features/notes/presentation/widgets/note_form_dialog.dart`), ditemukan dua celah:
1. Ketika tombol **Simpan** ditekan dengan judul kosong atau hanya spasi, `_submit()` langsung `return;` secara diam-diam tanpa menampilkan pesan kesalahan kepada pengguna.
2. Tombol **Simpan** belum memiliki `Key('save-note-button')` sehingga sulit ditargetkan secara semantik dalam pengujian widget dan integrasi.

**Output sebelum perbaikan** (`flutter test test/week12_notes_qa_test.dart`):

```text
00:01 +5 -1: Widget Test — Validasi Form & Regresi NoteFormDialog menampilkan error validasi saat judul kosong atau hanya spasi (regresi) [E]
  The finder "Found 0 widgets with key [<'save-note-button'>]: []" (used in a call to "tap()") could not find any matching widgets.
00:02 +8 -3: Some tests failed.
```

**Perbaikan:** Menambahkan state `_titleError` yang menampilkan `'Judul catatan tidak boleh kosong'` pada `InputDecoration.errorText` saat judul kosong/spasi, membersihkan error ketika pengguna mengetik teks valid, serta menambahkan `Key('save-note-button')` dan `Key('cancel-note-button')`.

**Output sesudah perbaikan** (`flutter test test/week12_notes_qa_test.dart`):

```text
00:02 +11: All tests passed!
```

---

## Pengujian Integrasi 

File `integration_test/app_test.dart` dan `test_driver/integration_test.dart` telah disusun untuk memanggil `app.main()` dan menjalankan alur end-to-end (validasi kosong → tambah catatan → pencarian → buka detail → hapus catatan).

Perintah yang diuji pada perangkat lokal:

```powershell
flutter test integration_test/app_test.dart -d windows
```


---

## Bukti Screenshot (Layout Mobile 390×844)

| Beranda Awal | Validasi Judul Kosong (Regresi) | Catatan Berhasil Ditambahkan | Pencarian Catatan |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/01-home-notes.png" width="190" alt="Beranda Catatan Saya Minggu 12"> | <img src="screenshots/02-validasi-judul-kosong.png" width="190" alt="Error validasi judul catatan kosong"> | <img src="screenshots/03-catatan-ditambahkan.png" width="190" alt="Catatan baru tampil di daftar"> | <img src="screenshots/04-pencarian-catatan.png" width="190" alt="Hasil pencarian catatan"> |
| `01-home-notes.png` | `02-validasi-judul-kosong.png` | `03-catatan-ditambahkan.png` | `04-pencarian-catatan.png` |

---

## Bukti(`analyze`, `format`, `test`, `coverage`)

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| **Static Analysis** | `flutter analyze` | `No issues found! (ran in 17.1s)` |
| **Code Formatting** | `dart format --output=none --set-exit-if-changed lib test integration_test test_driver` | `Formatted 89 files (0 changed)` |
| **Unit & Widget Tests** | `flutter test --coverage` | `00:29 +161: All tests passed!` |
| **Code Coverage** | `coverage/lcov.info` | **85.8%** (`1795 / 2091` baris) |

```text
$ flutter analyze
Analyzing 12-week-12-testing-quality-assurance...
No issues found! (ran in 17.1s)

$ dart format --output=none --set-exit-if-changed lib test integration_test test_driver
Formatted 89 files (0 changed) in 0.27 seconds.

$ flutter test --coverage
00:29 +161: All tests passed!
```

### Ringkasan Cakupan Berkas Utama (`coverage/lcov.info`)

| Berkas | Baris Tercakup |
| --- | --- |
| `lib/features/notes/domain/usecases/add_note.dart` | 100.0% (6/6) |
| `lib/features/notes/domain/usecases/search_notes.dart` | 100.0% (7/7) |
| `lib/features/notes/data/repositories/note_repository_impl.dart` | 100.0% (10/10) |
| `lib/features/notes/presentation/providers/notes_providers.dart` | 100.0% (21/21) |
| `lib/features/notes/presentation/widgets/note_search_bar.dart` | 100.0% (23/23) |
| `lib/features/notes/presentation/widgets/note_tile.dart` | 100.0% (51/51) |
| `lib/features/notes/presentation/widgets/note_form_dialog.dart` | 94.6% (35/37) |
| `lib/features/notes/presentation/pages/notes_page.dart` | 82.5% (132/160) |
| `lib/features/notes/presentation/pages/note_detail_page.dart` | 78.3% (47/60) |
| `lib/features/ai/presentation/pages/chat_screen.dart` | 93.4% (169/181) |
| `lib/features/performance/presentation/pages/perf_lab_page.dart` | 96.5% (82/85) |

---

## Cara Menjalankan

```powershell
cd 12-week-12-testing-quality-assurance
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter test
flutter test --coverage
```
---

## Refleksi Praktikum

1. **Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?**
   Validasi diam-diam pada `NoteFormDialog` ketika pengguna menekan tombol **Simpan** dengan judul kosong atau hanya spasi. Secara kasat mata dialog tidak tertutup, tetapi pengguna tidak mendapat umpan balik error sama sekali. Tanpa widget test regresi, perilaku ini mudah terlewat.
2. **Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?**
   `NoteRepository` (melalui `FakeNoteRepository`) dan `AiRepository` (melalui `FakeAiRepository`). Dengan fake yang mendukung injeksi `error` dan `Completer` (`pendingFetch`), pengujian dapat memverifikasi state *loading*, data kosong, dan kegagalan jaringan/database secara deterministik tanpa bergantung pada SQLite lokal, koneksi internet, atau `Future.delayed`.
3. **Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?**
   Widget test berjalan cepat (dalam hitungan detik untuk puluhan skenario) dan mampu mengisolasi setiap state UI (`loading`, `empty`, `error`, validasi form) secara presisi. Sementara itu, *integration test* memverifikasi keterhubungan seluruh lapisan aplikasi (`app.main()`, GoRouter, Riverpod, dan penyimpanan nyata) dalam satu alur pengguna yang utuh.
