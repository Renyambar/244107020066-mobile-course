import 'dart:typed_data';

/// Hasil rekaman suara sementara yang siap dikirim untuk transkripsi.
class RecordedAudio {
  const RecordedAudio({
    required this.bytes,
    required this.mimeType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String mimeType;
  final String fileName;
}
