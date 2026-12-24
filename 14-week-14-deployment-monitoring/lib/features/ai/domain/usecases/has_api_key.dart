import '../repositories/ai_repository.dart';

/// Memeriksa apakah API key sudah tersimpan di perangkat.
class HasApiKey {
  const HasApiKey(this._repository);

  final AiRepository _repository;

  Future<bool> call() => _repository.hasApiKey();
}
