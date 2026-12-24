import '../entities/recorded_audio.dart';

/// Kontrak perekam suara agar UI tidak bergantung langsung pada plugin `record`.
abstract interface class VoiceRecorder {
  bool get isRecording;

  Future<void> start();

  /// Menghentikan rekaman dan mengembalikan audio, atau `null` bila kosong.
  Future<RecordedAudio?> stop();

  Future<void> cancel();

  Future<void> dispose();
}
