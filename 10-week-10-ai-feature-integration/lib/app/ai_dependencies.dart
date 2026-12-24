import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../features/ai/data/answer_cache.dart';
import '../features/ai/data/datasources/ai_service.dart';
import '../features/ai/data/datasources/voice_recorder_impl.dart';
import '../features/ai/data/repositories/ai_repository_impl.dart';
import '../features/ai/domain/repositories/ai_repository.dart';
import '../features/ai/domain/repositories/voice_recorder.dart';
import '../features/ai/domain/usecases/clear_api_key.dart';
import '../features/ai/domain/usecases/describe_image.dart';
import '../features/ai/domain/usecases/has_api_key.dart';
import '../features/ai/domain/usecases/recognize_text.dart';
import '../features/ai/domain/usecases/save_api_key.dart';
import '../features/ai/domain/usecases/send_ai_message.dart';
import '../features/ai/domain/usecases/transcribe_audio.dart';

/// Composition root fitur AI: merakit data source, repository, dan use case.
/// Lapisan presentation hanya mengimpor provider dari file ini.

final aiKeyStoreProvider = Provider<KeyValueStore>((ref) {
  return const SecureKeyValueStore();
});

final aiServiceProvider = Provider<AiService>((ref) {
  final service = AiService(store: ref.watch(aiKeyStoreProvider));
  ref.onDispose(service.dispose);
  return service;
});

final answerCacheProvider = Provider<AnswerCache>((ref) {
  return AnswerCache();
});

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  return AiRepositoryImpl(
    ref.watch(aiServiceProvider),
    cache: ref.watch(answerCacheProvider),
  );
});

final sendAiMessageProvider = Provider<SendAiMessage>((ref) {
  return SendAiMessage(ref.watch(aiRepositoryProvider));
});

final recognizeTextProvider = Provider<RecognizeText>((ref) {
  return RecognizeText(ref.watch(aiRepositoryProvider));
});

final describeImageProvider = Provider<DescribeImage>((ref) {
  return DescribeImage(ref.watch(aiRepositoryProvider));
});

final transcribeAudioProvider = Provider<TranscribeAudio>((ref) {
  return TranscribeAudio(ref.watch(aiRepositoryProvider));
});

final saveApiKeyProvider = Provider<SaveApiKey>((ref) {
  return SaveApiKey(ref.watch(aiRepositoryProvider));
});

final clearApiKeyProvider = Provider<ClearApiKey>((ref) {
  return ClearApiKey(ref.watch(aiRepositoryProvider));
});

final hasApiKeyProvider = Provider<HasApiKey>((ref) {
  return HasApiKey(ref.watch(aiRepositoryProvider));
});

final imagePickerProvider = Provider<ImagePicker>((ref) {
  return ImagePicker();
});

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final recorder = RecordVoiceRecorder();
  ref.onDispose(recorder.dispose);
  return recorder;
});
