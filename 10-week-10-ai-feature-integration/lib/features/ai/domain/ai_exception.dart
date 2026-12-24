/// Jenis kegagalan yang bisa dipetakan ke pesan ramah pengguna.
enum AiErrorKind {
  missingKey,
  invalidKey,
  quota,
  rateLimited,
  network,
  server,
  invalidResponse,
  emptyResponse,
  payloadTooLarge,
  unsupportedMedia,
  invalidInput,
  privacy,
  unknown,
}

/// Exception domain untuk seluruh operasi AI.
class AiException implements Exception {
  const AiException(this.kind, this.message);

  final AiErrorKind kind;

  /// Pesan yang aman ditampilkan ke pengguna (tanpa API key atau detail internal).
  final String message;

  /// Alasan singkat untuk label mode offline.
  String get fallbackReason => switch (kind) {
    AiErrorKind.missingKey => 'API key belum diatur',
    AiErrorKind.invalidKey => 'API key ditolak layanan AI',
    AiErrorKind.quota => 'batas permintaan harian tercapai',
    AiErrorKind.rateLimited => 'layanan AI sedang dibatasi',
    AiErrorKind.network => 'koneksi ke layanan AI gagal',
    AiErrorKind.server => 'layanan AI sedang sibuk',
    AiErrorKind.invalidResponse => 'respons AI tidak dapat dibaca',
    AiErrorKind.emptyResponse => 'AI mengembalikan jawaban kosong',
    AiErrorKind.payloadTooLarge => 'ukuran berkas terlalu besar',
    AiErrorKind.unsupportedMedia => 'format berkas tidak didukung',
    AiErrorKind.invalidInput => 'pertanyaan belum sesuai',
    AiErrorKind.privacy => 'data pribadi terdeteksi',
    AiErrorKind.unknown => 'layanan AI tidak tersedia',
  };

  @override
  String toString() => 'AiException($kind): $message';
}
