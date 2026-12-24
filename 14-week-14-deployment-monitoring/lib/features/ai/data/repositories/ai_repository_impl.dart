import 'dart:typed_data';

import '../../domain/ai_exception.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/ai_repository.dart';
import '../datasources/ai_service.dart';
import '../answer_cache.dart';

/// Implementasi [AiRepository] di atas [AiService] + cache jawaban sesi.
class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl(this._service, {AnswerCache? cache})
    : _cache = cache ?? AnswerCache();

  final AiService _service;
  final AnswerCache _cache;

  String _cacheKey(String prompt) {
    return prompt.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  @override
  Future<bool> hasApiKey() => _service.hasApiKey();

  @override
  Future<void> saveApiKey(String key) => _service.saveApiKey(key);

  @override
  Future<void> clearApiKey() => _service.clearApiKey();

  @override
  Future<String> ask(String question) async {
    final key = _cacheKey(question);
    final cached = _cache.get(key);
    if (cached != null) return cached;
    final answer = await _ensureText(_service.ask(question));
    _cache.put(key, answer);
    return answer;
  }

  @override
  Stream<String> streamAnswer({
    required String prompt,
    List<ChatMessage> history = const [],
  }) async* {
    final useCache = history.isEmpty;
    final key = _cacheKey(prompt);
    if (useCache) {
      final cached = _cache.get(key);
      if (cached != null) {
        yield cached;
        return;
      }
    }

    final buffer = StringBuffer();
    await for (final chunk in _service.streamAsk(
      prompt: prompt,
      history: history,
    )) {
      buffer.write(chunk);
      yield chunk;
    }
    final full = buffer.toString().trim();
    if (full.isEmpty) {
      throw const AiException(
        AiErrorKind.emptyResponse,
        'AI mengembalikan jawaban kosong.',
      );
    }
    if (useCache) _cache.put(key, full);
  }

  @override
  Future<String> extractText({
    required Uint8List bytes,
    required String mimeType,
  }) {
    return _ensureText(_service.recognizeText(bytes, mimeType));
  }

  @override
  Future<String> describeImage({
    required Uint8List bytes,
    required String mimeType,
  }) {
    return _ensureText(_service.describeImage(bytes, mimeType));
  }

  @override
  Future<String> transcribeAudio({
    required Uint8List bytes,
    required String mimeType,
  }) {
    return _ensureText(_service.speechToText(bytes, mimeType));
  }

  Future<String> _ensureText(Future<String> future) async {
    final text = (await future).trim();
    if (text.isEmpty) {
      throw const AiException(
        AiErrorKind.emptyResponse,
        'AI tidak mengembalikan teks. Coba lagi.',
      );
    }
    return text;
  }
}
