import '../ai_exception.dart';
import '../repositories/ai_repository.dart';

/// Menyimpan API key ke secure storage setelah validasi bentuk sederhana.
class SaveApiKey {
  const SaveApiKey(this._repository);

  final AiRepository _repository;

  Future<void> call(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      throw const AiException(
        AiErrorKind.invalidKey,
        'API key tidak boleh kosong.',
      );
    }
    if (key.length < 10 || RegExp(r'\s').hasMatch(key)) {
      throw const AiException(
        AiErrorKind.invalidKey,
        'API key tidak valid. Salin kunci lengkap tanpa spasi.',
      );
    }
    await _repository.saveApiKey(key);
  }
}
