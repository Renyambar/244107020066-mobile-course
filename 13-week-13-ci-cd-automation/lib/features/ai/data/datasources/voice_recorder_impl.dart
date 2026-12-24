import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../../domain/entities/recorded_audio.dart';
import '../../domain/repositories/voice_recorder.dart';
import 'audio_bytes_loader.dart';

/// Implementasi [VoiceRecorder] memakai plugin `record`.
///
/// Android/iOS: AAC-LC dalam berkas `.m4a`.
/// Web: WAV 16 kHz mono (format yang didukung Gemini untuk audio).
class RecordVoiceRecorder implements VoiceRecorder {
  AudioRecorder? _recorder;
  bool _recording = false;
  String _mimeType = 'audio/mp4';
  String _fileName = 'ai_voice.m4a';

  @override
  bool get isRecording => _recording;

  @override
  Future<void> start() async {
    if (_recording) return;
    final recorder = _recorder ??= AudioRecorder();
    final path = await createRecordingPath();

    if (kIsWeb) {
      _mimeType = 'audio/wav';
      _fileName = 'ai_voice.wav';
      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
    } else {
      _mimeType = 'audio/mp4';
      _fileName = 'ai_voice.m4a';
      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: path,
      );
    }
    _recording = true;
  }

  @override
  Future<RecordedAudio?> stop() async {
    final recorder = _recorder;
    if (recorder == null || !_recording) return null;
    String? path;
    try {
      path = await recorder.stop();
    } finally {
      _recording = false;
    }
    if (path == null || path.isEmpty) return null;

    try {
      final bytes = await loadAudioBytes(path);
      if (bytes.isEmpty) return null;
      return RecordedAudio(
        bytes: bytes,
        mimeType: _mimeType,
        fileName: _fileName,
      );
    } finally {
      await deleteRecordingFile(path);
    }
  }

  @override
  Future<void> cancel() async {
    if (!_recording) return;
    _recording = false;
    try {
      await _recorder?.cancel();
    } catch (_) {
      // Pembatalan rekaman tidak boleh melempar ke UI.
    }
  }

  @override
  Future<void> dispose() async {
    _recording = false;
    final recorder = _recorder;
    _recorder = null;
    try {
      await recorder?.dispose();
    } catch (_) {
      // Abaikan kegagalan dispose saat aplikasi ditutup.
    }
  }
}
