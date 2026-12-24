#  Minggu 10: Integrasi Fitur AI

| | |
| --- | --- |
| **Nama** | Reny Ambarwati |
| **NIM** | 244107020066 |
| **Kelas** | TI-3F |
| **Mata kuliah** | Pemrograman Mobile |
| **Modul** | [Minggu 10 — Integrasi Fitur AI] |

---

## Tangkapan Layar (Layout Mobile 390×844)

| Beranda + Tombol Tanya AI | Chat Empty State | Dialog API Key (Secure Storage) | Validasi Privasi (`PrivacyGuard`) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/01-home-tanya-ai.png" width="210" alt="Halaman utama dengan tombol Tanya AI"> | <img src="screenshots/02-chat-empty.png" width="210" alt="Empty state Asisten Catatan"> | <img src="screenshots/03-api-key-dialog.png" width="210" alt="Dialog API Key Gemini"> | <img src="screenshots/04-privacy-guard.png" width="210" alt="Penolakan input yang memuat NIK"> |
| `01-home-tanya-ai.png` | `02-chat-empty.png` | `03-api-key-dialog.png` | `04-privacy-guard.png` |

| Chat Streaming Response (SSE) | Fallback Mode Offline | Lampiran Media (OCR, Gambar, STT) |
| :---: | :---: | :---: |
| <img src="screenshots/05-chat-streaming.png" width="210" alt="Respons streaming Asisten AI"> | <img src="screenshots/06-chat-fallback.png" width="210" alt="Mode offline fallback dan tombol Coba lagi"> | <img src="screenshots/07-attachment-sheet.png" width="210" alt="Bottom sheet OCR, deskripsi gambar, dan STT"> |
| `05-chat-streaming.png` | `06-chat-fallback.png` | `07-attachment-sheet.png` |

---

## Ringkasan Implementasi per Langkah Modul

1. **Dependensi (`pubspec.yaml`):** menambahkan `http`, `flutter_secure_storage`, `image_picker`, `record`, dan `path_provider` bersama `flutter_riverpod`, `go_router`, serta `sqflite`.
2. **AI Service ([`lib/ai/ai_service.dart`](lib/ai/ai_service.dart) → [`AiService`](lib/features/ai/data/datasources/ai_service.dart)):**
   - Menyimpan dan membaca API key secara aman melalui `FlutterSecureStorage` (tidak pernah ditulis di source code maupun query string URL; dikirim via header `x-goog-api-key`).
   - Mendukung *non-streaming* (`ask`), *streaming* Server-Sent Events (`streamAsk` ke `streamGenerateContent?alt=sse`), `recognizeText` (OCR), `describeImage` (Image Understanding), dan `speechToText` (STT).
3. **Chat Interface ([`lib/features/chat_screen.dart`](lib/features/chat_screen.dart) → [`ChatScreen`](lib/features/ai/presentation/pages/chat_screen.dart)):**
   - Menampilkan streaming response secara bertahap dengan indikator loading, saran pertanyaan awal, status API key, strip peringatan privasi, dan tombol percakapan baru.
4. **OCR, Speech-to-Text, & Image Understanding:**
   - Pilihan media melalui [`AttachmentSheet`](lib/features/ai/presentation/widgets/attachment_sheet.dart) dengan validasi ukuran/format ([`AiLimits`](lib/features/ai/domain/ai_limits.dart)) dan dialog persetujuan pratinjau ([`showMediaConsentDialog`](lib/features/ai/presentation/widgets/media_consent_dialog.dart)) sebelum berkas dikirim ke API.
   - Hasil STT dimasukkan sebagai draf pada kolom input agar pengguna dapat meninjau atau menyunting sebelum dikirim.

Dokumentasi prompt sistem, user prompt, dan contoh output AI tersedia di [`docs/ai-log.md`](docs/ai-log.md).

---

## Tabel Risiko serta Mitigasi Privasi & Biaya

| Risiko | Dampak | Mitigasi yang Diterapkan |
| --- | --- | --- |
| Kebocoran API key di repositori | Penyalahgunaan kuota & tagihan | API key tidak disimpan di kode/Git; disimpan di `flutter_secure_storage` lewat [`ApiKeyDialog`](lib/features/ai/presentation/widgets/api_key_dialog.dart) dan dikirim lewat header `x-goog-api-key`. |
| Kebocoran data pribadi pengguna | Pelanggaran privasi (NIK, HP, email, alamat, kata sandi) | [`PrivacyGuard`](lib/features/ai/domain/privacy_guard.dart) memblokir input sebelum request jaringan; strip peringatan privasi tampil di layar chat; dialog persetujuan wajib sebelum unggah gambar/audio. |
| Lonjakan biaya & spam request | Kuota API cepat habis | Pembatasan lokal **20 permintaan/hari** ([`AiLimits.dailyRequestLimit`](lib/features/ai/domain/ai_limits.dart)), batas panjang prompt 500 karakter, batas media 4 MB, serta [`AnswerCache`](lib/features/ai/data/answer_cache.dart) untuk prompt berulang tanpa riwayat. |
| Layanan AI error / offline / API key kosong | Aplikasi macet atau pesan error membingungkan | Semua error dipetakan ke [`AiException`](lib/features/ai/domain/ai_exception.dart) berbahasa Indonesia dan dialihkan ke [`LocalFallback`](lib/features/ai/domain/local_fallback.dart) dengan badge `MODE OFFLINE` serta tombol **Coba lagi**. |
| Respons AI tidak relevan / halusinasi | Informasi keliru dianggap fakta | `AiPrompts.system` membatasi jawaban maks. 3 kalimat, jujur bila tidak tahu, dan layar chat menampilkan pengingat bahwa jawaban AI perlu diperiksa ulang. |

---

## Bukti Mesin Hijau (`flutter analyze` + `flutter test`)

```text
$ flutter analyze
Analyzing 10-week-10-ai-feature-integration...
No issues found! (ran in 6.4s)

$ flutter test
00:15 +144: All tests passed!
```

---

## Refleksi

1. **Fitur AI mana yang Anda integrasikan dan mengapa?**
   Fitur utama yang diintegrasikan adalah **Chat Asisten berbasis streaming SSE**, dilengkapi **OCR**, **Image Understanding**, dan **Speech-to-Text (STT)** pada aplikasi catatan lokal. Kombinasi ini relevan dengan aplikasi catatan karena pengguna dapat meringkas materi, menyalin teks dari foto papan tulis/dokumen, mendeskripsikan gambar untuk aksesibilitas, serta mendiktekan ide catatan lewat suara.
2. **Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?**
   Dengan menerapkan pertahanan berlapis: API key disimpan di `flutter_secure_storage` dan dikirim lewat header (bukan URL), [`PrivacyGuard`](lib/features/ai/domain/privacy_guard.dart) menolak pertanyaan yang mengandung pola NIK, nomor HP, email, alamat, atau kata sandi sebelum menyentuh jaringan, serta dialog persetujuan pratinjau media wajib dikonfirmasi sebelum gambar atau audio dikirim ke Gemini API.
3. **Fallback apa yang Anda sediakan jika layanan AI error?**
   Ketika API key belum diatur, jaringan terputus, atau server AI bermasalah, aplikasi menampilkan panduan terstruktur lokal dari [`LocalFallback`](lib/features/ai/domain/local_fallback.dart) dengan badge `MODE OFFLINE`, pesan error yang ramah dalam Bahasa Indonesia, dan tombol **Coba lagi** (`retryLast`) tanpa merusak riwayat percakapan yang valid.
4. **Satu hal yang Anda pelajari tentang UX fitur AI di mobile?**
   Responsivitas dan kejelasan status sangat menentukan kepercayaan pengguna: *streaming* membuat jawaban terasa cepat, indikator loading mencegah pengiriman ganda, dan menampilkan draf hasil STT di kolom input terlebih dahulu memberi kontrol penuh kepada pengguna sebelum pesan dikirim.

---

## Struktur Folder

```text
10-week-10-ai-feature-integration/
├── docs/
│   └── ai-log.md                     # Prompt sistem, user prompt, output awal, dan log verifikasi
├── lib/
│   ├── ai/ai_service.dart            # Re-ekspor AiService sesuai jalur modul
│   ├── app/                          # Composition root (dependencies, ai_dependencies, router)
│   ├── core/                         # Utilitas format tanggal
│   └── features/
│       ├── chat_screen.dart          # Re-ekspor ChatScreen sesuai jalur modul
│       ├── ai/                       # Fitur AI (domain, data, presentation)
│       └── notes/                    # Fitur Catatan Saya (Minggu 5–9)
├── screenshots/                      # 7 tangkapan layar layout mobile (390x844 @2x)
├── test/                             # 144 unit & widget test
├── tool/                             # Server statis, fixture Gemini, dan capture.mjs
├── pubspec.yaml
└── README.md
```
