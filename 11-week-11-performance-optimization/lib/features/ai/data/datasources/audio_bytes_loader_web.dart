import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<Uint8List> loadAudioBytes(String path) async {
  final response = await web.window.fetch(path.toJS).toDart;
  final buffer = await response.arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

Future<String> createRecordingPath() async => 'ai_voice.wav';

Future<void> deleteRecordingFile(String path) async {
  try {
    web.URL.revokeObjectURL(path);
  } catch (_) {
    // Blob URL yang sudah tidak aktif tidak masalah.
  }
}
