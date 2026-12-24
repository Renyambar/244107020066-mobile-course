import '../ai_exception.dart';
import '../entities/chat_message.dart';
import '../privacy_guard.dart';
import '../repositories/ai_repository.dart';

/// Validasi pertanyaan (privasi + batas panjang) lalu minta balasan streaming.
class SendAiMessage {
  const SendAiMessage(this._repository);

  final AiRepository _repository;

  Stream<String> call({
    required String prompt,
    List<ChatMessage> history = const [],
  }) {
    final error = PrivacyGuard.validate(prompt);
    if (error != null) {
      throw AiException(
        error == PrivacyGuard.privacyMessage
            ? AiErrorKind.privacy
            : AiErrorKind.invalidInput,
        error,
      );
    }
    return _repository.streamAnswer(prompt: prompt.trim(), history: history);
  }
}
