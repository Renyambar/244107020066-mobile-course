import 'dart:typed_data';

import 'package:week12_testing_quality_assurance/features/ai/data/datasources/ai_service.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/entities/chat_message.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/entities/recorded_audio.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/repositories/ai_repository.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/repositories/voice_recorder.dart';

/// Penyimpanan rahasia palsu di memori untuk unit test.
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

/// Repository AI palsu untuk test use case, provider, dan widget.
class FakeAiRepository implements AiRepository {
  FakeAiRepository({
    this.hasKey = false,
    this.answer = 'Jawaban palsu',
    this.streamError,
    this.streamHandler,
    this.mediaError,
    this.extractResult = 'Teks hasil OCR',
    this.describeResult = 'Deskripsi gambar palsu',
    this.transcribeResult = 'Transkrip suara palsu',
  });

  bool hasKey;
  String answer;
  Object? streamError;
  Stream<String> Function(String prompt, List<ChatMessage> history)?
  streamHandler;
  Object? mediaError;
  String extractResult;
  String describeResult;
  String transcribeResult;

  final List<String> savedKeys = [];
  final List<String> askPrompts = [];
  final List<String> streamPrompts = [];
  final List<List<ChatMessage>> streamHistory = [];
  final List<String> extractMimes = [];
  final List<String> describeMimes = [];
  final List<String> transcribeMimes = [];
  int clearCalls = 0;

  @override
  Future<bool> hasApiKey() async => hasKey;

  @override
  Future<void> saveApiKey(String key) async {
    hasKey = true;
    savedKeys.add(key);
  }

  @override
  Future<void> clearApiKey() async {
    hasKey = false;
    clearCalls++;
  }

  @override
  Future<String> ask(String question) async {
    askPrompts.add(question);
    return answer;
  }

  @override
  Stream<String> streamAnswer({
    required String prompt,
    List<ChatMessage> history = const [],
  }) {
    streamPrompts.add(prompt);
    streamHistory.add(List.of(history));
    final error = streamError;
    if (error != null) return Stream<String>.error(error);
    final handler = streamHandler;
    if (handler != null) return handler(prompt, history);
    return Stream<String>.fromIterable([answer]);
  }

  @override
  Future<String> extractText({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    extractMimes.add(mimeType);
    final error = mediaError;
    if (error != null) throw error;
    return extractResult;
  }

  @override
  Future<String> describeImage({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    describeMimes.add(mimeType);
    final error = mediaError;
    if (error != null) throw error;
    return describeResult;
  }

  @override
  Future<String> transcribeAudio({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    transcribeMimes.add(mimeType);
    final error = mediaError;
    if (error != null) throw error;
    return transcribeResult;
  }
}

/// Perekan suara palsu untuk widget test bottom sheet STT.
class FakeVoiceRecorder implements VoiceRecorder {
  FakeVoiceRecorder({RecordedAudio? nextAudio, this.startError})
    : nextAudio =
          nextAudio ??
          RecordedAudio(
            bytes: Uint8List.fromList([1, 2, 3, 4]),
            mimeType: 'audio/wav',
            fileName: 'ai_voice.wav',
          );

  RecordedAudio? nextAudio;
  Object? startError;
  bool _recording = false;
  int startCalls = 0;
  int stopCalls = 0;
  int cancelCalls = 0;

  @override
  bool get isRecording => _recording;

  @override
  Future<void> start() async {
    startCalls++;
    final error = startError;
    if (error != null) throw error;
    _recording = true;
  }

  @override
  Future<RecordedAudio?> stop() async {
    stopCalls++;
    _recording = false;
    return nextAudio;
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    _recording = false;
  }

  @override
  Future<void> dispose() async {
    _recording = false;
  }
}

/// Pembantu membuat pesan cepat untuk test.
ChatMessage userMessage(String text) => ChatMessage(
  id: 'u-$text',
  role: ChatRole.user,
  text: text,
  createdAt: DateTime(2026, 12, 23, 9),
);
