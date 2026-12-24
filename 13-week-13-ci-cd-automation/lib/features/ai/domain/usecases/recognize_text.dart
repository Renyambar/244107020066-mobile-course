import 'dart:typed_data';

import '../ai_exception.dart';
import '../ai_limits.dart';
import '../repositories/ai_repository.dart';

/// OCR: mengubah gambar dokumen/pengumuman menjadi teks.
class RecognizeText {
  const RecognizeText(this._repository);

  final AiRepository _repository;

  Future<String> call({required Uint8List bytes, required String mimeType}) {
    final error = AiLimits.validateImage(bytes, mimeType);
    if (error != null) {
      throw AiException(
        error.contains('4 MB')
            ? AiErrorKind.payloadTooLarge
            : error.contains('Format')
            ? AiErrorKind.unsupportedMedia
            : AiErrorKind.invalidInput,
        error,
      );
    }
    return _repository.extractText(bytes: bytes, mimeType: mimeType);
  }
}
