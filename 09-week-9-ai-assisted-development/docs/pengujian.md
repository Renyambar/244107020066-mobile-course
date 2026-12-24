# Pengujian & Verifikasi — Minggu 9

Semua perintah dijalankan dari folder `09-week-9-ai-assisted-development/`.
Output mentah tersimpan di [`evidence/`](evidence/).

## 1. Gerbang mutu akhir

| Pemeriksaan | Perintah | Output |
| --- | --- | --- |
| Analisis statis | `flutter analyze` | `No issues found! (ran in 3.5s)` — [`evidence/04-final-analyze.txt`](evidence/04-final-analyze.txt) |
| Format | `dart format --output=none --set-exit-if-changed .` | `Formatted 29 files (0 changed) in 0.12 seconds.` — [`evidence/05-final-format.txt`](evidence/05-final-format.txt) |
| Unit + widget test | `flutter test` | `00:02 +28: All tests passed!` — [`evidence/06-final-test.txt`](evidence/06-final-test.txt) |
| Build web | `flutter build web --release` | `√ Built build\web` |
| Grep arsitektur | PowerShell `Select-String` | domain bebas package/Flutter/data/SQLite/Dio (0); presentation bebas data/SQLite (0); import data hanya di `lib/app/dependencies.dart`; `searchFuzzy` 0 — [`evidence/07-grep-arsitektur.txt`](evidence/07-grep-arsitektur.txt) |

## 2. Bukti test merah → hijau

```text
# SEBELUM perbaikan (draft AI di docs/ai-draft/search_notes.draft.dart.txt)
$ flutter test test/search_notes_test.dart
00:00 +4 -5: Some tests failed.
  - filter judul mengabaikan huruf besar/kecil: Expected length <2>, Actual []
  - query hanya spasi dianggap kosong: Expected length <4>, Actual []
  - query kapital dan spasi tepi: Expected length <1>, Actual []
  - urutan catatan asli dipertahankan: Expected [1, 3], Actual []
  - hasActiveQuery false untuk query kosong/spasi: Expected false, Actual true

# SESUDAH perbaikan (final)
$ flutter test test/search_notes_test.dart
00:00 +9: All tests passed!
```

Bukti lengkap: [`evidence/03-red-test-draft.txt`](evidence/03-red-test-draft.txt)
dan [`evidence/06-final-test.txt`](evidence/06-final-test.txt).

## 3. Rincian test

| File | Jumlah | Skenario penting |
| --- | ---: | --- |
| `test/search_notes_test.dart` | 9 | query kosong, query spasi, case-insensitive (`belanja` → 2), trim + kapital (`  FLUTTER ` → 1), hanya judul bukan body, tidak cocok → kosong, urutan dipertahankan, daftar tidak dimutasi, `hasActiveQuery` |
| `test/notes_page_search_test.dart` | 4 | ketik `belanja` → 2 dari 3 catatan + info; `zzz-tak-ada` → `Catatan tidak ditemukan` + tap `Hapus pencarian` mengembalikan daftar & mengosongkan field; query kosong → semua tampil; database kosong → `Belum ada catatan` |
| `test/notes_providers_test.dart` | 6 | `notesProvider` load; `visibleNotesProvider` filter case-insensitive & reset; hasil kosong; `addNote` via notifier; `deleteNote`; `noteDetailProvider` |
| `test/note_repository_impl_test.dart` | 4 | insert id, urutan terbaru, get null, delete |
| `test/note_model_test.dart` | 3 | round-trip map, kolom null aman, fromEntity |
| `test/add_note_test.dart` | 2 | trim judul/isi, tolak judul kosong |

## 4. Uji manual 3 query (layout mobile 390×844)

Aplikasi dibangun ke web (`flutter build web --release`), disajikan statis di
`http://127.0.0.1:8081`, lalu dipotret satu per satu dengan Playwright
(`tool/capture.mjs`). Setiap skenario adalah proses browser baru yang selalu
ditutup di blok `finally`, sehingga tidak ada data yang terbawa ke skenario
berikutnya.

| # | Skenario | Input | Hasil yang terlihat | Screenshot |
| --- | --- | --- | --- | --- |
| 1 | Query kosong | tidak mengetik apa pun | 5 kartu catatan tampil; search field menampilkan `Cari judul catatan…` dan ikon kaca pembesar; badge jumlah `5` di AppBar; tombol `Tulis` di kanan bawah | [`01-query-kosong.png`](../screenshots/01-query-kosong.png) |
| 2 | Query cocok | `belajar` | hanya `Catatan belajar Flutter` yang tampil; info `1 dari 5 catatan cocok dengan "belajar"`; ikon hapus (X) di field muncul | [`02-query-cocok.png`](../screenshots/02-query-cocok.png) |
| 3 | Query tidak cocok | `zzz-tak-ada` | info `0 dari 5 catatan cocok dengan "zzz-tak-ada"`; ilustrasi lingkaran + ikon `search_off`; judul `Catatan tidak ditemukan`; pesan bantuan; tombol `Hapus pencarian` | [`03-query-tidak-cocok.png`](../screenshots/03-query-tidak-cocok.png) |

Catatan: ketiga screenshot sudah diperiksa secara visual — gambar utuh
(780×1688 px, rasio 390×844 @2x), teks terbaca, dan tidak ada tooltip/hover yang
menutupi.

## 5. Reproduksi screenshot satu per satu

```powershell
# Terminal 1 — server statis
cd tool
npm install
node serve.mjs ../build/web 8081

# Terminal 2 — satu perintah = satu skenario = browser dibuka lalu ditutup
cd tool
node capture.mjs query-kosong     ../screenshots/01-query-kosong.png
node capture.mjs query-cocok      ../screenshots/02-query-cocok.png
node capture.mjs query-tidak-cocok ../screenshots/03-query-tidak-cocok.png
```

Log eksekusi tiap skenario: [`evidence/08-capture-01-query-kosong.txt`](evidence/08-capture-01-query-kosong.txt),
[`evidence/09-capture-02-query-cocok.txt`](evidence/09-capture-02-query-cocok.txt),
[`evidence/10-capture-03-query-tidak-cocok.txt`](evidence/10-capture-03-query-tidak-cocok.txt).

## 6. Ketergantungan tool screenshot

- `tool/package.json` memakai `playwright-core` (browser sistem: Edge/Chrome).
- Server statis `tool/serve.mjs` tanpa dependensi eksternal; mendukung MIME
  `.wasm`, `.js`, `.png`, dll.
- `web/sqlite3.wasm` dan `web/sqflite_sw.js` dihasilkan dari
  `dart run sqflite_common_ffi_web:setup` agar SQLite berjalan di web.
