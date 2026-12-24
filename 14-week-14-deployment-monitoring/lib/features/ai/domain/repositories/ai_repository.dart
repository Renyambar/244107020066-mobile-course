import 'dart:typed_data';

import '../entities/chat_message.dart';

/// Kontrak fitur AI di lapisan domain. Implementasi (HTTP + secure storage)
/// berada di lapisan data dan dirakit di composition root.
abstract interface class AiRepository {
  Future<bool> hasApiKey();

  Future<void> saveApiKey(String key);

  Future<void> clearApiKey();

  /// Pertanyaan sekali jalan (tanpa streaming).
  Future<String> ask(String question);

  /// Balasan streaming berupa potongan teks dari Server-Sent Events.
  Stream<String> streamAnswer({
    required String prompt,
    List<ChatMessage> history = const [],
  });

  Future<String> extractText({
    required Uint8List bytes,
    required String mimeType,
  });

  Future<String> describeImage({
    required Uint8List bytes,
    required String mimeType,
  });

  Future<String> transcribeAudio({
    required Uint8List bytes,
    required String mimeType,
  });
}
