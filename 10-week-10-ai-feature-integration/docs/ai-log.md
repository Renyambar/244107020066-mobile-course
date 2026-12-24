# AI Log — Minggu 10: AI Feature Integration

- **Nama:** Reny Ambarwati
- **NIM:** 244107020066
- **Kelas:** TI-3F
- **Mata kuliah:** Pemrograman Mobile
- **App ID / Package:** `week10_ai_notes`
- **Modul:** [Minggu 10 — Integrasi Fitur AI](https://jti-polinema.github.io/flutter-codelab/10-minggu-10-ai-feature-integration/index.html#0)
- **Basis proyek:** Melanjutkan aplikasi **Catatan Saya** (Minggu 5–9) dengan struktur *feature-first Clean Architecture* dan Riverpod 3, menambahkan fitur **Asisten Catatan AI** (`/ai`).

---

## 1. Fitur AI yang Diintegrasikan

1. **Chat Asisten dengan Streaming Response (SSE)** — mengirim pertanyaan ke Gemini API (`streamGenerateContent?alt=sse`) dan menampilkan potongan jawaban secara *real-time* dengan indikator loading.
2. **OCR (Optical Character Recognition)** — memilih gambar dari galeri/kamera, menampilkan dialog persetujuan pratinjau media, lalu mengekstrak teks menggunakan Gemini Vision (`AiPrompts.ocrInstruction`).
3. **Image Understanding** — mendeskripsikan isi gambar dalam Bahasa Indonesia maksimal 3 kalimat untuk aksesibilitas (`AiPrompts.describeInstruction`).
4. **Speech-to-Text (STT)** — merekam suara melalui `VoiceRecorderSheet`, meminta persetujuan pengguna, lalu mengonversi audio menjadi draf teks di kolom input (`AiPrompts.speechInstruction`).
5. **Keamanan, Privasi, & Kontrol Biaya** — penyimpanan API key di `flutter_secure_storage`, `PrivacyGuard` (menolak NIK, nomor HP, email, alamat, kata sandi/OTP), `AnswerCache` lokal, batas 20 permintaan/hari (`AiLimits.dailyRequestLimit`), serta `LocalFallback` saat offline/error.

---

## 2. Prompt Sistem (System Prompt & Media Instructions)

Semua prompt didefinisikan terpusat di [`lib/features/ai/domain/prompts.dart`](../lib/features/ai/domain/prompts.dart):

### 2.1 System Prompt Chat
```text
Kamu adalah Asisten Catatan yang ramah untuk aplikasi catatan lokal.
Jawab dalam Bahasa Indonesia, maksimal tiga kalimat, gunakan bahasa
sederhana, dan jangan mengarang data pribadi, jadwal, atau kebijakan
resmi. Jika informasi tidak tersedia, katakan dengan jujur. Tolak
permintaan yang memuat data pribadi seperti NIK, nomor telepon, email,
alamat, atau kata sandi.
```

### 2.2 Prompt Instruksi Media (OCR, Deskripsi Gambar, STT)
- **OCR:**
  ```text
  Ekstrak seluruh teks yang terlihat pada gambar. Pertahankan urutan
  baris. Jangan mengarang teks yang tidak ada. Jika tidak ada teks,
  jawab: "Tidak ada teks yang terbaca."
  ```
- **Image Understanding:**
  ```text
  Deskripsikan isi gambar secara singkat dalam Bahasa Indonesia maksimal
  tiga kalimat untuk membantu aksesibilitas. Jangan menebak identitas
  pribadi atau data sensitif.
  ```
- **Speech-to-Text:**
  ```text
  Transkripsikan ucapan pada audio ini menjadi teks Bahasa Indonesia.
  Kembalikan hanya teks transkrip tanpa penjelasan tambahan.
  ```

---

## 3. Contoh User Prompt & Output Awal AI

### Skenario A — Chat Streaming (Saran Pertanyaan)
- **User Prompt:**
  ```text
  Bagaimana tips belajar fokus saat menyusun catatan?
  ```
- **Output Awal AI (Streaming SSE):**
  ```text
  Tentu! Untuk belajar fokus saat menyusun catatan, gunakan teknik Pomodoro 25 menit dan matikan notifikasi. Setelah selesai, rangkum poin utama dengan kalimatmu sendiri.
  ```

### Skenario B — Penjagaan Privasi (`PrivacyGuard`)
- **User Prompt:**
  ```text
  NIK saya 3507123456789012 tolong cek
  ```
- **Output Sistem (Diblokir sebelum ke jaringan):**
  ```text
  Pertanyaan berisi data pribadi (NIK, nomor HP, email, atau alamat). Hapus data tersebut sebelum mengirim ke AI.
  ```

### Skenario C — Fallback Mode Offline (`LocalFallback`)
- **User Prompt:**
  ```text
  Bagaimana tips belajar fokus saat menyusun catatan?
  ```
- **Output Fallback (ketika API key belum diatur / jaringan error):**
  ```text
  Layanan AI belum bisa dihubungi, jadi ini panduan lokal untuk "Bagaimana tips belajar fokus saat menyusun catatan?":
  1. Tulis satu pertanyaan inti dan poin yang sudah kamu ketahui.
  2. Pecah menjadi tiga langkah kecil yang bisa dikerjakan hari ini.
  3. Periksa ulang catatan lokalmu, lalu tanyakan ke dosen atau teman bila masih ragu.
  ```

---

## 4. Catatan Verifikasi & Perbaikan Kode

Saat verifikasi awal dengan `flutter analyze` dan `flutter test`, ditemukan beberapa kendala yang telah diperbaiki dan diverifikasi ulang:

1. **Test `AiService` (`test/ai_service_test.dart`):**
   - Penulisan simbol `ApiService` diperbaiki menjadi `AiService`, parameter `now` pada helper `_service` dibuat deterministik (`DateTime(2026, 12, 23)`), dan argumen `audioBytes` pada uji validasi format audio dilengkapi.
2. **Overflow Layout pada `ChatMessageBubble` (`lib/features/ai/presentation/widgets/chat_message_bubble.dart`):**
   - Header `Row` pada bubble asisten yang menampilkan badge panjang (`DESKRIPSI GAMBAR`) mengalami *RenderFlex overflow* 15 px di layar mobile 390 px; diganti menggunakan `Wrap` agar responsif tanpa overflow.
3. **Deteksi MIME Gambar (`lib/features/ai/presentation/pages/chat_screen.dart` & `test/chat_screen_test.dart`):**
   - `_imageMime` kini memprioritaskan `file.mimeType` sebelum ekstensi nama berkas, serta menjaga fallback nama berkas ketika `file.name` kosong.
4. **Retry & Riwayat Fallback (`lib/features/ai/presentation/providers/ai_providers.dart`):**
   - `retryLast()` kini mempertahankan ID bubble fallback saat mengganti dengan jawaban baru, dan `_historyWindow()` mengecualikan pasangan pesan pengguna yang berakhir dengan respons fallback agar tidak ikut terkirim ke riwayat percakapan berikutnya.

Hasil verifikasi akhir:
- `flutter analyze`: **No issues found!**
- `flutter test`: **144/144 tests passed!**
