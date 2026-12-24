# AI Log — Minggu 9: AI-Assisted Development / Vibe Coding

- **Nama:** Reny Ambarwati
- **NIM:** 244107020066
- **Kelas:** TI-3F
- **Mata kuliah:** Pemrograman Mobile
- **Fitur yang dikerjakan dengan AI:** pencarian judul catatan (*real-time*) + empty state
- **Basis proyek:** Offline Notes Minggu 5 yang sudah mengikuti pola feature-first Clean Architecture Minggu 7 (bukan proyek baru dari nol)

Dokumen ini menyimpan jejak lengkap siklus:

```text
Prompt -> Generate -> Verify -> Test -> Refactor -> Explain
```

Semua output terminal di bawah ini adalah output nyata dari folder
`09-week-9-ai-assisted-development/` dan tersimpan di [`docs/evidence/`](evidence/).
Kode draft AI yang belum diverifikasi diarsipkan di [`docs/ai-draft/`](ai-draft/)
dan **tidak** ikut dikompilasi.

---

## 1. Prompt — formula 5 slot

Prompt mentah lengkap ada di [`docs/ai-draft/prompt.md`](ai-draft/prompt.md).
Ringkasan lima slot:

| Slot | Isi prompt |
| --- | --- |
| **Peran** | Senior Flutter developer yang paham Clean Architecture dan Riverpod 3 |
| **Konteks** | Offline Notes feature-first `presentation -> domain <- data`; kontrak `NoteRepository`; `NoteModel` + SQLite tabel `notes`; Riverpod 3.5.0, go_router 18.2.1, sqflite 2.4.8, Dart 3.13.1 |
| **Tugas** | Tambah pencarian judul catatan real-time + empty state saat tidak ada yang cocok |
| **Batas** | Jangan ubah skema DB, jangan tambah package, `domain/` bebas Flutter/Riverpod/sqflite/data/, widget tidak boleh memanggil SQLite, maks 80 baris untuk kode fitur inti |
| **Output** | Use case di `domain/usecases/search_notes.dart`, provider Riverpod, widget empty state, minimal 3 test case |

Perbandingan prompt:

```text
BURUK : "buatkan search notes yang keren di Flutter pakai Riverpod"
BAIK  : "Tambah search judul notes. presentation -> domain <- data.
         Jangan panggil SQLite dari widget. Query kosong tampilkan semua.
         Sertakan empty state + test query cocok/tidak cocok."
```

Konteks yang dikirim hanya struktur folder, kontrak `NoteRepository`, dan versi
package. Tidak ada token, API key, password, atau data pribadi; bila ada nilai
rahasia akan diganti placeholder seperti `TOKEN_PLACEHOLDER`.

---

## 2. Generate — output awal AI (sebelum verifikasi)

Output awal AI terdiri dari dua file yang diarsipkan apa adanya:

1. [`ai-draft/search_notes.draft.dart.txt`](ai-draft/search_notes.draft.dart.txt)
   - use case `SearchNotes` dengan filter `note.title.contains(query)` yang
     **case-sensitive** dan tidak melakukan `trim()`.
2. [`ai-draft/notes_search_controller.draft.dart.txt`](ai-draft/notes_search_controller.draft.dart.txt)
   - `StateProvider` (API lama Riverpod),
   - `ref.read(noteRepositoryProvider)` tanpa definisi,
   - `repository.searchFuzzy(query)` yang **tidak ada** di `NoteRepositoryImpl`,
   - import langsung `data/repositories/note_repository_impl.dart` dari
     presentation.

Draft tersebut sempat ditempel ke `lib/` untuk direproduksi, lalu diverifikasi.
Setelah perbaikan, draft dipindahkan ke `docs/ai-draft/` dan kode final ditulis
ulang di `lib/`.

---

## 3. Verifikasi 6 langkah

| Langkah | Yang dicek | Hasil nyata | Bukti |
| --- | --- | --- | --- |
| 1. Baca tiap baris | Tandai yang belum dipahami | Ditemukan 3 error API + filter case-sensitive tanpa trim | [`01-analyze-draft.txt`](evidence/01-analyze-draft.txt), [`03-red-test-draft.txt`](evidence/03-red-test-draft.txt) |
| 2. Cek import | `domain/` bebas Flutter/Dio/SQLite; presentation tidak impor data | Draft controller melanggar; final `domain/` hanya impor relatif internal domain dan `presentation/` tidak impor `data/` | [`07-grep-arsitektur.txt`](evidence/07-grep-arsitektur.txt) |
| 3. Cek API | Method benar-benar ada di kontrak/implementasi | `searchFuzzy` hanya muncul 1× di draft controller, 0 definisi di repository; `StateProvider` tidak tersedia dari import utama Riverpod 3.5 | [`01-analyze-draft.txt`](evidence/01-analyze-draft.txt), [`02-grep-searchFuzzy.txt`](evidence/02-grep-searchFuzzy.txt) |
| 4. Analyze | `flutter analyze` sampai nol warning | Draft: **3 issues** → final: **No issues found!** | [`01-analyze-draft.txt`](evidence/01-analyze-draft.txt), [`04-final-analyze.txt`](evidence/04-final-analyze.txt) |
| 5. Test | Unit + widget test | Draft: **4 lulus, 5 gagal** → final: **28 test lulus** (9 test search murni + 4 widget test pencarian) | [`03-red-test-draft.txt`](evidence/03-red-test-draft.txt), [`06-final-test.txt`](evidence/06-final-test.txt) |
| 6. Uji manual | Query kosong, cocok, tak cocok | 5 catatan tampil; `belajar` → 1 hasil; `zzz-tak-ada` → empty state + tombol reset | [`08-capture-01-query-kosong.txt`](evidence/08-capture-01-query-kosong.txt), [`09-capture-02-query-cocok.txt`](evidence/09-capture-02-query-cocok.txt), [`10-capture-03-query-tidak-cocok.txt`](evidence/10-capture-03-query-tidak-cocok.txt) |

Output `flutter analyze` pada draft:

```text
error - The function 'StateProvider' isn't defined ... - notes_search_controller.dart:8:34 - undefined_function
error - Undefined name 'noteRepositoryProvider' ... - notes_search_controller.dart:14:33 - undefined_identifier
error - The method 'searchFuzzy' isn't defined for the type 'NoteRepositoryImpl' ... - notes_search_controller.dart:15:36 - undefined_method
3 issues found.
```

Output final:

```text
$ flutter analyze
Analyzing 09-week-9-ai-assisted-development...
No issues found! (ran in 3.5s)

$ dart format --output=none --set-exit-if-changed .
Formatted 29 files (0 changed) in 0.12 seconds.

$ flutter test
00:02 +28: All tests passed!
```

---

## 4. Bukti wajib — halusinasi & bug yang ditemukan

### 4.1 Method fiktif: `repository.searchFuzzy(query)`

- **Klaim AI:** pencarian cukup memanggil `repository.searchFuzzy(query)` pada
  `NoteRepositoryImpl`.
- **Cara membuktikan:**
  1. `flutter analyze` → `undefined_method` pada
     `notes_search_controller.dart:15:36` (lihat
     [`01-analyze-draft.txt`](evidence/01-analyze-draft.txt)).
  2. Grep seluruh `lib/`: `searchFuzzy` hanya muncul di baris pemanggilan draft;
     tidak ada definisi di `domain/repositories/` maupun
     `data/repositories/`.

```text
== Semua kemunculan 'searchFuzzy' di lib/ ==
lib\features\notes\presentation\controllers\notes_search_controller.dart:15: final notes = await repository.searchFuzzy(query);

== Kemunculan 'searchFuzzy' di domain/repositories + data/repositories ==
(0 temuan) - method searchFuzzy tidak pernah didefinisikan di kontrak maupun implementasi repository.

== Method publik NoteRepositoryImpl ==
Future<List<Note>> fetchNotes()
Future<Note?> getNote(int id)
Future<Note> addNote({required String title, required String body})
Future<void> deleteNote(int id)
```

Sumber: [`02-grep-searchFuzzy.txt`](evidence/02-grep-searchFuzzy.txt).
**Keputusan:** ditolak; controller draft dihapus. Pencarian dilakukan use case
murni `SearchNotes` atas daftar catatan yang sudah di-fetch repository, bukan
method baru di repository.

### 4.2 API kadaluarsa: `StateProvider` di Riverpod 3

- **Klaim AI:** query disimpan di `StateProvider<String>` yang diimpor dari
  `package:flutter_riverpod/flutter_riverpod.dart`.
- **Bukti:** `flutter analyze` melaporkan
  `The function 'StateProvider' isn't defined` (`undefined_function`). Pada
  Riverpod 3.5, `StateProvider` berada di paket legacy dan tidak lagi menjadi
  API utama.
- **Perbaikan:** memakai `NotifierProvider<SearchQueryNotifier, String>` dengan
  `Notifier<String>`:

```dart
class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final searchQueryProvider =
    NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);
```

### 4.3 Logika yakin tapi salah: filter case-sensitive & tanpa trim

- **Klaim AI:** `notes.where((note) => note.title.contains(query))` sudah benar.
- **Reproduksi:** query `belanja` (huruf kecil) seharusnya menemukan
  `Belanja mingguan` dan `BELANJA akhir bulan`; query `   ` seharusnya dianggap
  kosong sehingga semua catatan tampil.
- **Bukti test merah** (`flutter test test/search_notes_test.dart`):

```text
query yang hanya berisi spasi dianggap kosong [E]
  Expected: an object with length of <4>
    Actual: []
filter judul mengabaikan huruf besar/kecil [E]
  Expected: an object with length of <2>
    Actual: []
query kapital dan spasi tepi tetap menemukan judul [E]
  Expected: an object with length of <1>
    Actual: []
hasActiveQuery false untuk query kosong/spasi [E]
  Expected: false
    Actual: <true>
00:00 +4 -5: Some tests failed.
```

- **Akar masalah:** `String.contains` di Dart peka huruf besar/kecil dan spasi
  di tepi query tidak dibuang, sehingga query dianggap aktif tetapi tidak
  mencocokkan apa pun.
- **Perbaikan kecil di use case domain:**

```dart
List<Note> call(List<Note> notes, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return List<Note>.unmodifiable(notes);

  return notes
      .where((note) => note.title.toLowerCase().contains(needle))
      .toList(growable: false);
}

bool hasActiveQuery(String query) => query.trim().isNotEmpty;
```

- **Bukti hijau:** `flutter test test/search_notes_test.dart` →
  `00:00 +9: All tests passed!`.

---

## 5. Debug dengan test merah

| Tahap | Tindakan di proyek ini |
| --- | --- |
| 1. Reproduksi | Jalankan test dengan query `belanja`, `  FLUTTER `, dan `   `; catat langkah + input pemicu bug |
| 2. Isolasi | Semua aturan pencarian berada di `SearchNotes.call(notes, query)` — fungsi murni tanpa SQLite/Flutter |
| 3. Test merah | `test/search_notes_test.dart` dijalankan terhadap draft → 4 lulus, 5 gagal ([`03-red-test-draft.txt`](evidence/03-red-test-draft.txt)) |
| 4. Perbaiki kecil | Tambah `trim().toLowerCase()` pada query dan judul; `hasActiveQuery` memakai `trim()`; jalankan ulang test + analyze |
| 5. Catat akar masalah | `String.contains` case-sensitive dan query spasi dianggap aktif; bug ini tercatat di bagian 4.3 |

Tidak ada prompt perbaikan berupa "fix dong" tanpa bukti; setiap perbaikan
disertai output test/analyze di `docs/evidence/`.

---

## 6. Refactor ke lapisan yang benar

Alur dependensi final:

```text
NotesPage / NoteSearchBar / SearchEmptyState / NoteTile
        │ (UI saja: render + callback)
        ▼
NotesNotifier / SearchQueryNotifier / visibleNotesProvider
        │ (state saja; state query ada di presentation)
        ▼
SearchNotes (domain murni) ── GetNotes / AddNote / DeleteNote / GetNote
        │
        ▼
NoteRepository (kontrak domain) ◄── NoteRepositoryImpl (data)
                                           │
                                           ▼
                              SqfliteNoteLocalDataSource ── SQLite
```

Perubahan hasil refactor:

1. **Hapus `presentation/controllers/notes_search_controller.dart`** — file
   draft AI yang memanggil `searchFuzzy`, memakai `StateProvider`, dan
   mengimpor data layer. Tidak ada file ini di `lib/` final.
2. **Pindahkan aturan filter ke `SearchNotes`** di
   `lib/features/notes/domain/usecases/search_notes.dart` (22 baris, murni
   Dart, hanya impor `../entities/note.dart`).
3. **Pisahkan composition root** ke `lib/app/dependencies.dart` — satu-satunya
   file yang mengimpor `data/`; presentation hanya mengimpor provider dari
   `app/dependencies.dart`.
4. **Pecah UI menjadi widget kecil**:
   - `widgets/note_search_bar.dart` → `NoteSearchBar` + `SearchResultSummary`
   - `widgets/search_empty_state.dart` → empty state + tombol reset
   - `widgets/note_form_dialog.dart` → dialog tambah catatan
   - `pages/notes_page.dart` → `_NotesAppBar`, `_NotesList`, `_EmptyLibrary`,
     `_ErrorState`; method logika di `_NotesPageState` (`_onQueryChanged`,
   `_clearSearch`, `_openAddDialog`, `_confirmDelete`, `_buildContent`) masing-
   masing di bawah 40 baris.
5. **Hapus import lintas layer**: hasil grep
   [`07-grep-arsitektur.txt`](evidence/07-grep-arsitektur.txt):
   - `domain/` mengimpor package eksternal/Flutter/data/SQLite/Dio → **0 temuan**
   - `presentation/` mengimpor `data/` atau akses SQLite → **0 temuan**
   - import `data/` hanya ada di `lib/app/dependencies.dart`
   - sisa `searchFuzzy` di `lib/` → **0 temuan**

---

## 7. Peran AI & AI Prompt Challenge

Prompt review yang dipakai (tersimpan di
[`ai-draft/prompt.md`](ai-draft/prompt.md)):

```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation -> domain <- data), Riverpod 3, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.
```

Tiga temuan dan keputusan (rincian di
[`ai-review-vs-keputusan.md`](ai-review-vs-keputusan.md)):

| # | Temuan | Level | Keputusan | Bukti / alasan teknis |
| --- | --- | --- | --- | --- |
| 1 | Filter `contains` case-sensitive dan tidak `trim()` | Blocker | **DITERIMA** + diperbaiki | Red test: expected 2, actual 0; whitespace expected 4, actual 0; query `belajar` kini menemukan `Catatan belajar Flutter` |
| 2 | Controller draft memanggil `searchFuzzy`, memakai `StateProvider` legacy, dan impor data layer langsung | Blocker | **DITERIMA** + controller dihapus | `flutter analyze`: 3 error; grep: 0 definisi `searchFuzzy`; final: `NotifierProvider` + composition root `app/dependencies.dart` + grep arsitektur 0 temuan |
| 3 | Pindahkan filter ke query SQLite `WHERE title LIKE ?` / FTS di repository | Saran | **DITOLAK** dengan alasan teknis | Daftar catatan lokal berukuran kecil; filter in-memory di domain murni O(n) dan langsung mengikuti ketikan tanpa I/O per keystroke; menjaga `domain/` bebas SQLite dan mudah diuji tanpa DB (9 unit test murni); SQLite tetap hanya untuk persistensi. FTS5 butuh migrasi skema dan menambah kompleksitas build web/wasm |

Keputusan per file:

| File | Keputusan | Alasan |
| --- | --- | --- |
| `domain/usecases/search_notes.dart` | **Terima + refactor** | Logika AI diperbaiki (`trim().toLowerCase()`) dan dijadikan use case murni |
| `presentation/controllers/notes_search_controller.dart` (draft) | **Tolak + hapus** | API fiktif `searchFuzzy`, `StateProvider` legacy, melanggar dependency rule |
| `presentation/providers/notes_providers.dart` | **Terima + refactor** | `StateProvider` diganti `NotifierProvider`; state daftar & query dipisah; memakai use case dari composition root |
| `app/dependencies.dart` | **Tulis manual** | Composition root: satu-satunya tempat merakit data source → repository → use case |
| `presentation/widgets/search_empty_state.dart` | **Terima** | Empty state + tombol reset; diuji widget test |
| `presentation/widgets/note_search_bar.dart` | **Terima + pecah** | `NoteSearchBar` dan `SearchResultSummary` dipisah agar widget kecil dan fokus |
| `presentation/widgets/note_form_dialog.dart` | **Tulis manual (refactor)** | Dialog tambah catatan dipisah dari `NotesPage`; validasi judul tetap di use case `AddNote` |
| `presentation/pages/notes_page.dart` | **Terima + refactor** | Hanya merender state terfilter + meneruskan aksi; method logika < 40 baris |
| `test/search_notes_test.dart` | **Terima + kembangkan** | 9 test murni: kosong, spasi, case-insensitive, trim, judul saja, tidak cocok, urutan, imutabilitas, `hasActiveQuery` |
| `test/notes_page_search_test.dart` | **Terima + kembangkan** | 4 widget test: filter + info jumlah, empty state + reset, query kosong, database kosong |

Verification checklist:

- [x] Minimal 1 temuan AI terbukti benar (grep/test) lalu diperbaiki → temuan 1 & 2.
- [x] Minimal 1 temuan AI ditolak dengan alasan teknis tertulis → temuan 3.
- [x] Keputusan tiap file tercatat: terima, terima + refactor, atau tolak + tulis manual.
- [x] Tiap keputusan bisa dijelaskan tanpa membuka AI (lihat bagian 8).

---

## 8. Explain — penjelasan tanpa membuka AI

- **Kenapa filter ada di `SearchNotes`, bukan di widget?** Supaya aturan bisnis
  (case-insensitive, trim, hanya judul) bisa diuji tanpa Flutter/SQLite dan
  tidak terduplikasi di UI. Widget hanya memanggil provider.
- **Kenapa memakai `visibleNotesProvider`?** Provider menurunkan daftar
  terfilter dari `notesProvider` (data dari SQLite) dan `searchQueryProvider`
  (state UI). Perubahan query langsung memicu rebuild daftar tanpa query ulang
  ke database.
- **Kenapa `StateProvider` diganti `NotifierProvider`?** Riverpod 3.5 yang
  terpasang tidak menyediakan `StateProvider` dari import utama; `Notifier`
  adalah API yang benar dan lolos analyze.
- **Kenapa SQLite tidak melakukan `LIKE`?** Dataset lokal kecil dan pencarian
  dilakukan setiap ketikan; filter murni di domain lebih sederhana, tanpa I/O
  per karakter, dan menjaga `domain/` tidak bergantung pada database.
- **Apa yang terjadi saat query tidak cocok?** `visibleNotesProvider` berisi
  daftar kosong, `NotesPage` membedakan "database kosong" (`Belum ada catatan`)
  dari "hasil pencarian kosong" (`SearchEmptyState`: `Catatan tidak ditemukan`
  + tombol `Hapus pencarian` yang mengosongkan controller dan state query).
- **Kenapa ada `app/dependencies.dart`?** Itu composition root; hanya file itu
  yang boleh mengenal `NoteRepositoryImpl`/`SqfliteNoteLocalDataSource`,
  sehingga presentation tetap hanya tahu kontrak domain.

---

## 9. Testing & output tiap langkah

Perintah verifikasi akhir (dari folder proyek):

```bash
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
```

| File test | Jumlah | Fokus |
| --- | ---: | --- |
| `test/search_notes_test.dart` | 9 | Use case domain murni: query kosong/spasi, case-insensitive, trim, judul saja, tidak cocok, urutan, imutabilitas, `hasActiveQuery` |
| `test/notes_page_search_test.dart` | 4 | Widget: filter + info jumlah, empty state + reset, query kosong, database kosong |
| `test/notes_providers_test.dart` | 6 | Riverpod: load, filter query, query tak cocok, add, delete, detail |
| `test/note_repository_impl_test.dart` | 4 | Repository + fake data source lokal |
| `test/note_model_test.dart` | 3 | Serialisasi `NoteModel` |
| `test/add_note_test.dart` | 2 | Validasi & trim judul di use case `AddNote` |
| **Total** | **28** | **All tests passed!** |

Output lengkap: [`06-final-test.txt`](evidence/06-final-test.txt).

Perintah test search saja:

```bash
flutter test test/search_notes_test.dart
# 00:00 +9: All tests passed!

flutter test test/notes_page_search_test.dart
# 00:0x +4: All tests passed!
```

Uji manual 3 query + screenshot layout mobile 390×844:

| # | Query | Hasil teramati | Screenshot | Log |
| --- | --- | --- | --- | --- |
| 1 | kosong | 5 catatan tampil; kotak pencarian menampilkan hint `Cari judul catatan…`; badge jumlah `5` | [`01-query-kosong.png`](../screenshots/01-query-kosong.png) | [`08-capture-01-query-kosong.txt`](evidence/08-capture-01-query-kosong.txt) |
| 2 | `belajar` | Hanya `Catatan belajar Flutter` tampil; baris info `1 dari 5 catatan cocok dengan "belajar"` (membuktikan case-insensitive) | [`02-query-cocok.png`](../screenshots/02-query-cocok.png) | [`09-capture-02-query-cocok.txt`](evidence/09-capture-02-query-cocok.txt) |
| 3 | `zzz-tak-ada` | Info `0 dari 5 catatan cocok dengan "zzz-tak-ada"`; empty state `Catatan tidak ditemukan` + tombol `Hapus pencarian` | [`03-query-tidak-cocok.png`](../screenshots/03-query-tidak-cocok.png) | [`10-capture-03-query-tidak-cocok.txt`](evidence/10-capture-03-query-tidak-cocok.txt) |

Screenshot diambil dengan `tool/capture.mjs` (Playwright + build web) pada
viewport **390×844, deviceScaleFactor 2** — satu skenario satu proses browser,
browser ditutup setelah foto diambil, dan kursor dijauhkan ke pojok agar tidak
ada hover/tooltip yang menutupi UI. Hasil ketiga PNG sudah diperiksa visual dan
terlihat utuh.

---

## 10. Error umum yang muncul di proyek ini

| Gejala | Penyebab | Solusi yang dipakai |
| --- | --- | --- |
| `The method 'searchFuzzy' isn't defined` | Halusinasi method dari AI | Grep kontrak & implementasi → 0 definisi → hapus controller draft, gunakan use case murni |
| `The function 'StateProvider' isn't defined` | Contoh kode Riverpod versi lama | Ganti dengan `NotifierProvider` sesuai Riverpod 3.5 |
| `Undefined name 'noteRepositoryProvider'` | Controller draft berada di luar composition root | Hapus controller; provider dirakit di `lib/app/dependencies.dart` |
| Test search merah untuk query huruf kecil/spasi | `String.contains` case-sensitive, query tidak di-trim | Normalisasi `query.trim().toLowerCase()` dan `title.toLowerCase()` di `SearchNotes` |
| Empty state tidak bisa dibedakan dari database kosong | Awalnya hanya ada satu state kosong | `NotesPage` mengecek `allNotes.isEmpty` lebih dulu; bila ada catatan tetapi hasil filter kosong, tampilkan `SearchEmptyState` + tombol reset |
| Import lintas layer | Provider didefinisikan di file presentation sambil mengimpor data | Composition root `lib/app/dependencies.dart`; grep arsitektur 0 temuan |

---

## 11. Checklist verifikasi mandiri (Mini Project / Industry Challenge)

- [x] Fitur kecil dengan AI: pencarian judul catatan + empty state.
- [x] Prompt inti 5 slot, konteks yang ditempel, dan output awal AI tersimpan
      di `docs/ai-log.md` + `docs/ai-draft/`.
- [x] Bukti mesin hijau (`flutter analyze`, `dart format`, `flutter test`) di
      README dan `docs/evidence/`.
- [x] Tabel terima/tolak saran AI + alasan teknis + bukti grep/test.
- [x] Screenshot layout mobile (`screenshots/01-query-kosong.png`,
      `02-query-cocok.png`, `03-query-tidak-cocok.png`) terlihat jelas.
- [x] `docs/`, `README.md`, `screenshots/` ada di
      `09-week-9-ai-assisted-development/`.
- [x] Mampu menjelaskan setiap keputusan tanpa membuka AI (bagian 8).

---

## 12. Refleksi

1. **Satu halusinasi AI yang ditemukan dan cara membuktikannya:**
   AI memanggil `repository.searchFuzzy(query)` padahal method itu tidak ada.
   Dibuktikan dengan `flutter analyze` (`undefined_method`) dan grep yang
   menunjukkan hanya ada satu kemunculan (pemanggilan) serta nol definisi di
   `domain/repositories` dan `data/repositories`. Temuan sampingan:
   `StateProvider` tidak tersedia di import utama Riverpod 3.5.

2. **Prompt yang paling membantu dan apa yang diubah:**
   Prompt 5 slot yang menyebut kontrak `NoteRepository`, batas layer, dan versi
   package. Yang saya tambahkan saat iterasi: larangan eksplisit `domain/`
   mengimpor package, larangan menambah skema database, dan permintaan 3 test
   kasus. Meski begitu AI tetap mengusulkan `StateProvider` dan `searchFuzzy`,
   jadi verifikasi 6 langkah tetap tidak bisa dilewati.

3. **Satu refactor yang dilakukan pada kode AI:**
   Menghapus controller draft yang mencampur state, akses repository, dan API
   fiktif; memindahkan aturan pencarian ke `SearchNotes` murni; memindahkan
   perakitan dependensi ke `lib/app/dependencies.dart`; dan memecah halaman
   menjadi `NoteSearchBar`, `SearchResultSummary`, `NoteFormDialog`,
   `SearchEmptyState`, serta `NoteTile`.

4. **Keputusan terima/tolak yang paling sulit:**
   Menolak saran memindahkan pencarian ke query SQLite `LIKE`/FTS. Terlihat
   lebih "benar" karena memanfaatkan database, tetapi untuk daftar catatan
   lokal kecil hal itu menambah I/O tiap ketikan, migrasi skema, dan
   ketergantungan domain pada SQLite. Filter in-memory di use case murni lebih
   sederhana, cepat, dan seluruh aturannya bisa diuji tanpa database.

---

## Referensi

- [Modul Minggu 9 — AI-Assisted Development / Vibe Coding](https://jti-polinema.github.io/flutter-codelab/09-minggu-9-ai-assisted-development-vibe-coding/index.html#0)
- [Riverpod: Getting started](https://riverpod.dev/docs/introduction/getting_started)
- [Flutter: Using IDEs and static analysis](https://docs.flutter.dev/tools/using-ide)
- [Dart: Linter rules](https://dart.dev/tools/linter-rules)
