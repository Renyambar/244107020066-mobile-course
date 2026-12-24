import '../repositories/ai_repository.dart';

/// Menghapus API key dari secure storage perangkat.
class ClearApiKey {
  const ClearApiKey(this._repository);

  final AiRepository _repository;

  Future<void> call() => _repository.clearApiKey();
}
