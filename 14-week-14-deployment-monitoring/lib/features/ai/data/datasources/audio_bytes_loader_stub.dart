import 'dart:typed_data';

Future<Uint8List> loadAudioBytes(String path) {
  throw UnsupportedError('Pemuatan audio tidak didukung di platform ini.');
}

Future<String> createRecordingPath() async => 'ai_voice.tmp';

Future<void> deleteRecordingFile(String path) async {}
