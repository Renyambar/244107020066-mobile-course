import 'dart:typed_data';

/// Batas ukuran, format, dan jumlah permintaan agar biaya AI terkendali.
class AiLimits {
  const AiLimits._();

  static const int maxPromptCharacters = 500;
  static const int maxMediaBytes = 4 * 1024 * 1024; // 4 MB
  static const int dailyRequestLimit = 20;

  static const Set<String> imageMimeTypes = {
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
  };

  static const Set<String> audioMimeTypes = {
    'audio/mp4',
    'audio/m4a',
    'audio/x-m4a',
    'audio/aac',
    'audio/mpeg',
    'audio/mp3',
    'audio/wav',
    'audio/x-wav',
    'audio/ogg',
    'audio/flac',
    'audio/x-flac',
  };

  /// Mengembalikan pesan kesalahan, atau `null` bila gambar valid.
  static String? validateImage(Uint8List bytes, String mimeType) {
    final normalized = mimeType.toLowerCase().trim();
    if (bytes.isEmpty) return 'Gambar kosong. Pilih gambar lain.';
    if (bytes.length > maxMediaBytes) {
      return 'Ukuran gambar melebihi batas 4 MB. Pilih gambar yang lebih kecil.';
    }
    if (!imageMimeTypes.contains(normalized)) {
      return 'Format gambar harus JPG, PNG, atau WebP.';
    }
    return null;
  }

  /// Mengembalikan pesan kesalahan, atau `null` bila audio valid.
  static String? validateAudio(Uint8List bytes, String mimeType) {
    final normalized = mimeType.toLowerCase().trim();
    if (bytes.isEmpty) return 'Rekaman kosong. Coba rekam ulang.';
    if (bytes.length > maxMediaBytes) {
      return 'Ukuran audio melebihi batas 4 MB. Rekam lebih singkat.';
    }
    if (!audioMimeTypes.contains(normalized)) {
      return 'Format audio tidak didukung layanan AI.';
    }
    return null;
  }
}
