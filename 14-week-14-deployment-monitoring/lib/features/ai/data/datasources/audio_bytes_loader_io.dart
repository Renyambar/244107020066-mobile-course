import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<Uint8List> loadAudioBytes(String path) => File(path).readAsBytes();

Future<String> createRecordingPath() async {
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  return '${dir.path}${Platform.pathSeparator}ai_voice_$stamp.m4a';
}

Future<void> deleteRecordingFile(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } catch (_) {
    // Berkas sementara gagal dihapus tidak boleh menggagalkan alur utama.
  }
}
