import 'ai_limits.dart';

/// Penjaga privasi sebelum teks dikirim ke AI API.
///
/// Modul Minggu 10 melarang NIK, nomor telepon, alamat, dan data sensitif
/// dikirim ke penyedia AI. Alih-alih meredaksi diam-diam, input yang memuat
/// pola tersebut ditolak agar pengguna menghapus sendiri datanya.
class PrivacyGuard {
  const PrivacyGuard._();

  static const String privacyMessage =
      'Pertanyaan berisi data pribadi (NIK, nomor HP, email, atau alamat). '
      'Hapus data tersebut sebelum mengirim ke AI.';

  static final RegExp _nik = RegExp(r'(?<!\d)\d{16}(?!\d)');
  static final RegExp _phone = RegExp(
    r'(?<!\d)(?:\+62|62|0)8[1-9][0-9]{6,11}(?!\d)',
  );
  static final RegExp _email = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _address = RegExp(
    r'\b(jl\.?|jalan|rt\s*\d|rw\s*\d|kelurahan|kecamatan|kode\s*pos)\b',
    caseSensitive: false,
  );
  static final RegExp _secret = RegExp(
    r'\b(kata\s*sandi|password|pin|otp|rekening|no\.?\s*rekening)\b',
    caseSensitive: false,
  );

  /// `null` bila aman, atau pesan kesalahan yang siap ditampilkan.
  static String? validate(String input) {
    final text = input.trim();
    if (text.isEmpty) {
      return 'Tulis pertanyaan terlebih dahulu.';
    }
    if (text.length > AiLimits.maxPromptCharacters) {
      return 'Pertanyaan maksimal ${AiLimits.maxPromptCharacters} karakter. '
          'Ringkas pertanyaanmu.';
    }
    if (_nik.hasMatch(text) ||
        _phone.hasMatch(text) ||
        _email.hasMatch(text) ||
        _address.hasMatch(text) ||
        _secret.hasMatch(text)) {
      return privacyMessage;
    }
    return null;
  }

  /// `true` bila teks lolos pemeriksaan privasi.
  static bool isSafe(String input) => validate(input) == null;
}
