/// Jawaban panduan lokal saat layanan AI tidak dapat dipakai.
///
/// Sengaja tidak mengarang jawaban akademik; isinya langkah umum yang aman
/// dan diberi label mode offline di UI.
class LocalFallback {
  const LocalFallback._();

  static const String offlineBadge = 'MODE OFFLINE';

  static String answerFor(String prompt) {
    final compact = prompt.trim().replaceAll(RegExp(r'\s+'), ' ');
    final topic = compact.length > 64
        ? '${compact.substring(0, 61)}...'
        : compact;
    return 'Layanan AI belum bisa dihubungi, jadi ini panduan lokal untuk '
        '"$topic":\n'
        '1. Tulis satu pertanyaan inti dan poin yang sudah kamu ketahui.\n'
        '2. Pecah menjadi tiga langkah kecil yang bisa dikerjakan hari ini.\n'
        '3. Periksa ulang catatan lokalmu, lalu tanyakan ke dosen atau teman '
        'bila masih ragu.';
  }
}
