# Minggu 9: AI-Assisted Development / Vibe Coding


| | |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata kuliah** | Pemrograman Mobile |
| **App ID** | `com.renyambar.week9_ai_notes` |
| **Modul** | Minggu 9 — AI-Assisted Development / Vibe Coding |

---
## Tangkapan layar (layout mobile 390×844)

| Query kosong — semua catatan | Query cocok `belajar` | Query tidak cocok `zzz-tak-ada` |
| :---: | :---: | :---: |
| <img src="screenshots/01-query-kosong.png" width="260" alt="Lima catatan tampil saat query kosong"> | <img src="screenshots/02-query-cocok.png" width="260" alt="Pencarian belajar menemukan Catatan belajar Flutter"> | <img src="screenshots/03-query-tidak-cocok.png" width="260" alt="Empty state Catatan tidak ditemukan dengan tombol Hapus pencarian"> |
| `screenshots/01-query-kosong.png` | `screenshots/02-query-cocok.png` | `screenshots/03-query-tidak-cocok.png` |

---

## Fitur yang dibuat

- **Pencarian judul catatan *real-time*** — daftar langsung tersaring saat
  pengguna mengetik di kolom `Cari judul catatan…`.
- **Tidak peka huruf besar/kecil & toleran spasi** — query `  FLUTTER ` dan
  `belajar` sama-sama menemukan `Catatan belajar Flutter`.
- **Hanya mencocokkan judul**, bukan isi catatan.
- **Query kosong / spasi** → semua catatan ditampilkan kembali.
- **Empty state khusus pencarian** (`Catatan tidak ditemukan`) dengan pesan
  kontekstual dan tombol **Hapus pencarian** yang mengosongkan field sekaligus
  state query.
- **Baris ringkasan hasil** — `1 dari 5 catatan cocok dengan "belajar"`.
- **Pembedaan dua jenis kosong** — database belum punya catatan (`Belum ada
  catatan`) vs pencarian tidak menemukan hasil (`Catatan tidak ditemukan`).
- Fitur dasar tetap berjalan: tambah catatan (dialog `Tulis`), hapus dengan
  konfirmasi, tarik-untuk-refresh, halaman detail `/note/:id` lewat `go_router`,
  dan penyimpanan lokal SQLite.
---

## Stack & versi

| Komponen | Versi (pubspec.lock) | Peran |
| --- | --- | --- |
| Flutter / Dart | 3.47.1 stable / 3.13.1 | SDK aplikasi |
| `flutter_riverpod` | 3.5.0 (`^3.4.3`) | `AsyncNotifierProvider`, `NotifierProvider`, `Provider` |
| `go_router` | 18.2.1 (`^18.0.2`) | Rute `/` dan `/note/:id` |
| `sqflite` | 2.4.8 (`^2.4.4+2`) | SQLite native Android/iOS |
| `sqflite_common_ffi_web` | 1.2.2 (`^1.2.0`) | SQLite-wasm untuk demo web (SQLite 3.6.0) |
| `path` | 1.9.1 | Lokasi file database |
| `flutter_lints` | 6.0.0 | Aturan lint bawaan |
| `playwright-core` (dev, `tool/`) | ^1.64.1 | Pemotret screenshot layout mobile (Edge/Chrome sistem) |
---

## Arsitektur & struktur folder

```text
presentation (UI + state)  ──impor──▶  domain (entity, kontrak, use case murni)
       │                                    ▲
       └── impor provider ──▶ app/dependencies.dart ──merakit──▶ data (SQLite)
```

- `domain/` **hanya** memakai import relatif internal domain — tanpa Flutter,
  Riverpod, sqflite, Dio, maupun `data/`.
- `presentation/` tidak pernah menyentuh SQLite; ia hanya memakai provider.
- `lib/app/dependencies.dart` adalah **composition root** satu-satunya yang
  mengimpor `data/`.

```text
09-week-9-ai-assisted-development/
├── lib/
│   ├── main.dart                         # ProviderScope + tema + ?semantics=true
│   ├── app/
│   │   ├── dependencies.dart             # composition root (data source → repo → use case)
│   │   └── router.dart                   # go_router: / dan /note/:id
│   ├── core/format.dart                  # format tanggal murni Dart
│   └── features/notes/
│       ├── domain/
│       │   ├── entities/note.dart
│       │   ├── repositories/note_repository.dart
│       │   └── usecases/
│       │       ├── search_notes.dart     # ★ aturan pencarian murni
│       │       ├── get_notes.dart · get_note.dart
│       │       └── add_note.dart · delete_note.dart
│       ├── data/
│       │   ├── local/notes_db.dart       # sqflite / SQLite-wasm
│       │   ├── models/note_model.dart
│       │   ├── datasources/note_local_data_source.dart
│       │   └── repositories/note_repository_impl.dart
│       └── presentation/
│           ├── providers/notes_providers.dart
│           ├── pages/notes_page.dart · note_detail_page.dart
│           └── widgets/
│               ├── note_search_bar.dart      # NoteSearchBar + SearchResultSummary
│               ├── search_empty_state.dart   # empty state + tombol reset
│               ├── note_form_dialog.dart     # dialog tambah catatan
│               └── note_tile.dart
├── test/
│   ├── search_notes_test.dart            # 9 test domain murni
│   ├── notes_page_search_test.dart       # 4 widget test
│   ├── notes_providers_test.dart         # 6 test provider
│   ├── note_repository_impl_test.dart    # 4 test repository
│   ├── note_model_test.dart              # 3 test model
│   ├── add_note_test.dart                # 2 test use case
│   └── support/fakes.dart
├── docs/
│   ├── ai-log.md                         # prompt, output AI, verifikasi, refleksi
│   ├── ai-review-vs-keputusan.md         # 3 temuan review + keputusan per file
│   ├── pengujian.md                      # rincian test & uji manual
│   ├── ai-draft/                         # arsip output awal AI (tidak dikompilasi)
│   │   ├── prompt.md
│   │   ├── search_notes.draft.dart.txt
│   │   └── notes_search_controller.draft.dart.txt
│   └── evidence/                         # output terminal nyata (analyze/test/grep/capture)
├── screenshots/                          # 3 PNG layout mobile 390×844
├── tool/                                 # capture.mjs, serve.mjs, package.json
├── web/                                  # termasuk sqlite3.wasm & sqflite_sw.js
├── android/                              # target Android (sqflite native)
├── pubspec.yaml · pubspec.lock
└── README.md
```

---

## Alur AI: prompt → generate → verify → test → refactor → explain

| Tahap | Yang dilakukan | Output / bukti |
| --- | --- | --- |
| **1. Prompt** | Formula 5 slot (Peran, Konteks, Tugas, Batas, Output) dengan kontrak `NoteRepository`, versi package, larangan lintas layer | [`docs/ai-draft/prompt.md`](docs/ai-draft/prompt.md) |
| **2. Generate** | AI mengusulkan `SearchNotes` + `NotesSearchController`; keduanya diarsipkan apa adanya | [`search_notes.draft.dart.txt`](docs/ai-draft/search_notes.draft.dart.txt), [`notes_search_controller.draft.dart.txt`](docs/ai-draft/notes_search_controller.draft.dart.txt) |
| **3. Verify** | 6 langkah: baca baris, cek import, cek API, analyze, test, uji manual | Draft: **3 error analyze** + **5 test merah**; lihat [`evidence/01`](docs/evidence/01-analyze-draft.txt), [`02`](docs/evidence/02-grep-searchFuzzy.txt), [`03`](docs/evidence/03-red-test-draft.txt) |
| **4. Test** | Normalisasi `trim().toLowerCase()` di use case; test merah jadi hijau; tambah widget test empty state | `flutter test` → **28 test lulus** ([`evidence/06`](docs/evidence/06-final-test.txt)) |
| **5. Refactor** | Hapus controller draft; composition root `app/dependencies.dart`; pecah UI jadi widget kecil; `NotifierProvider` pengganti `StateProvider` | Grep arsitektur **0 temuan** ([`evidence/07`](docs/evidence/07-grep-arsitektur.txt)) |
| **6. Explain** | Ringkasan keputusan tanpa AI di [`docs/ai-log.md`](docs/ai-log.md) bagian 8 | — |

### Bukti temuan AI (wajib)

1. **Halusinasi method fiktif — `repository.searchFuzzy(query)`**
   - `flutter analyze` → `The method 'searchFuzzy' isn't defined for the type 'NoteRepositoryImpl'` ([`docs/evidence/01-analyze-draft.txt`](docs/evidence/01-analyze-draft.txt)).
   - Grep seluruh `lib/` → hanya **1 kemunculan** (pemanggilan di draft
     controller) dan **0 definisi** di `domain/repositories` maupun
     `data/repositories` ([`docs/evidence/02-grep-searchFuzzy.txt`](docs/evidence/02-grep-searchFuzzy.txt)).
   - Bonus temuan: **`StateProvider` tidak tersedia** dari import utama
     Riverpod 3.5 (`undefined_function`) → diganti
     `NotifierProvider<SearchQueryNotifier, String>`.
2. **Logika yakin tapi salah — filter case-sensitive tanpa trim**
   - Test merah: query `belanja` expected 2 hasil, actual `[]`; query `   `
     expected 4, actual `[]`; `hasActiveQuery('   ')` expected `false`, actual
     `true` ([`docs/evidence/03-red-test-draft.txt`](docs/evidence/03-red-test-draft.txt)).
   - Perbaikan: `final needle = query.trim().toLowerCase();` dan
     `note.title.toLowerCase().contains(needle)`.
   - Hijau: `flutter test test/search_notes_test.dart` → **+9: All tests passed!**
3. **Temuan review yang ditolak** — saran memindahkan filter ke query SQLite
   `WHERE title LIKE ?` / FTS5 ditolak dengan alasan teknis (data lokal kecil,
   menghindari I/O per ketikan, menjaga domain bebas SQLite, FTS butuh migrasi
   skema). Tabel lengkap 3 temuan + keputusan per file:
   [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md).

---

## Hasil verifikasi (output nyata)

Dijalankan dari `09-week-9-ai-assisted-development/`:

```text
$ flutter analyze
Analyzing 09-week-9-ai-assisted-development...
No issues found! (ran in 3.5s)

$ dart format --output=none --set-exit-if-changed .
Formatted 29 files (0 changed) in 0.12 seconds.

$ flutter test
00:02 +28: All tests passed!

$ flutter build web --release
√ Built build\web
```

| Pemeriksaan | Hasil | Bukti |
| --- | --- | --- |
| `flutter analyze` | No issues found! | [`docs/evidence/04-final-analyze.txt`](docs/evidence/04-final-analyze.txt) |
| `dart format --set-exit-if-changed .` | 29 files, 0 changed | [`docs/evidence/05-final-format.txt`](docs/evidence/05-final-format.txt) |
| `flutter test` | **28 test lulus** (search 9, widget search 4, provider 6, repository 4, model 3, add note 2) | [`docs/evidence/06-final-test.txt`](docs/evidence/06-final-test.txt) |
| Grep arsitektur | `domain/` bebas package/Flutter/data/SQLite/Dio: **0**; `presentation/` impor data/SQLite: **0**; `searchFuzzy` di `lib/`: **0** | [`docs/evidence/07-grep-arsitektur.txt`](docs/evidence/07-grep-arsitektur.txt) |
| Uji manual 3 query | kosong → 5 catatan; `belajar` → 1 hasil; `zzz-tak-ada` → empty state + reset | 3 PNG di [`screenshots/`](screenshots/) + [`docs/pengujian.md`](docs/pengujian.md) |

---

## Cara menjalankan

### Prasyarat

- Flutter 3.47+ (Dart 3.13+) dan Git.
- Untuk screenshot web: Node.js 22+ dan Microsoft Edge/Google Chrome.
- Untuk Android: perangkat/emulator dengan USB debugging (opsional; mesin ini
  memakai build web + viewport mobile untuk dokumentasi).

### Aplikasi

```bash
cd 09-week-9-ai-assisted-development
flutter pub get

# Web (SQLite-wasm). File wasm sudah tersedia di web/; bila hilang jalankan:
# dart run sqflite_common_ffi_web:setup
flutter run -d chrome

# Android (sqflite native)
flutter run -d <device-id>
```

### Test & analisis

```bash
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
flutter test test/search_notes_test.dart        # khusus domain search
flutter test test/notes_page_search_test.dart   # widget empty state + reset
```


## Uji manual 3 query

| Skenario | Input | Hasil yang terlihat | Screenshot |
| --- | --- | --- | --- |
| Query kosong | — | 5 kartu catatan; hint `Cari judul catatan…`; badge jumlah `5` | [`01-query-kosong.png`](screenshots/01-query-kosong.png) |
| Query cocok | `belajar` | hanya `Catatan belajar Flutter`; info `1 dari 5 catatan cocok dengan "belajar"`; tombol X di field | [`02-query-cocok.png`](screenshots/02-query-cocok.png) |
| Query tidak cocok | `zzz-tak-ada` | info `0 dari 5 catatan cocok dengan "zzz-tak-ada"`; empty state `Catatan tidak ditemukan` + tombol `Hapus pencarian` | [`03-query-tidak-cocok.png`](screenshots/03-query-tidak-cocok.png) |

Widget test `notes_page_search_test.dart` juga menekan tombol
`Hapus pencarian` dan memastikan daftar penuh kembali serta field teks kosong.

---

## Checklist verifikasi mandiri

- [v] Prompt 5 slot + konteks proyek di [`docs/ai-log.md`](docs/ai-log.md) dan
      [`docs/ai-draft/prompt.md`](docs/ai-draft/prompt.md).
- [v] `flutter analyze` bersih, `dart format --set-exit-if-changed .` bersih,
      `flutter test` hijau (28 test).
- [v] 1 temuan AI terbukti benar + diperbaiki (`searchFuzzy`, `StateProvider`,
      filter case-sensitive) dan 1 temuan ditolak beralasan teknis (SQL
      `LIKE`/FTS).
- [v] Keputusan tiap file terdokumentasi (terima / terima + refactor / tolak +
      tulis manual) di [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md).
- [v] Mampu menjelaskan tiap keputusan tanpa membuka AI (bagian 8
      [`docs/ai-log.md`](docs/ai-log.md)).
- [v] Screenshot layout mobile terlihat utuh: 3 PNG di [`screenshots/`](screenshots/).
- [v] `README.md`, `docs/`, `screenshots/`, `lib/`, `test/` lengkap di
      `09-week-9-ai-assisted-development/`.

---

## Dokumentasi lengkap

- [`docs/ai-log.md`](docs/ai-log.md) — prompt, output awal AI, verifikasi 6
  langkah, bukti halusinasi/bug, debug test merah, refactor, AI Prompt
  Challenge, output tiap langkah, refleksi.
- [`docs/ai-review-vs-keputusan.md`](docs/ai-review-vs-keputusan.md) — 3 temuan
  review + level + bukti, tabel keputusan tiap file, checklist verifikasi.
- [`docs/pengujian.md`](docs/pengujian.md) — rincian 28 test, output analyze/
  format/test, uji manual, cara reproduksi screenshot satu per satu.
- [`docs/evidence/`](docs/evidence/) — file teks output terminal nyata.
- [`docs/ai-draft/`](docs/ai-draft/) — arsip prompt dan kode draft AI sebelum
  verifikasi (tidak ikut dikompilasi).
- [`screenshots/`](screenshots/) — 3 screenshot layout mobile 390×844.
