/// Kumpulan prompt yang dipakai aplikasi.
///
/// System prompt membatasi persona, bahasa, panjang jawaban, dan privasi.
/// Prompt media dipisah agar OCR tidak mencampur tugas dengan deskripsi gambar.
class AiPrompts {
  const AiPrompts._();

  static const String system =
      'Kamu adalah Asisten Catatan yang ramah untuk aplikasi catatan lokal. '
      'Jawab dalam Bahasa Indonesia, maksimal tiga kalimat, gunakan bahasa '
      'sederhana, dan jangan mengarang data pribadi, jadwal, atau kebijakan '
      'resmi. Jika informasi tidak tersedia, katakan dengan jujur. Tolak '
      'permintaan yang memuat data pribadi seperti NIK, nomor telepon, email, '
      'alamat, atau kata sandi.';

  static const String ocrInstruction =
      'Ekstrak seluruh teks yang terlihat pada gambar. Pertahankan urutan '
      'baris. Jangan mengarang teks yang tidak ada. Jika tidak ada teks, '
      'jawab: "Tidak ada teks yang terbaca."';

  static const String describeInstruction =
      'Deskripsikan isi gambar secara singkat dalam Bahasa Indonesia maksimal '
      'tiga kalimat untuk membantu aksesibilitas. Jangan menebak identitas '
      'pribadi atau data sensitif.';

  static const String speechInstruction =
      'Transkripsikan ucapan pada audio ini menjadi teks Bahasa Indonesia. '
      'Kembalikan hanya teks transkrip tanpa penjelasan tambahan.';
}
