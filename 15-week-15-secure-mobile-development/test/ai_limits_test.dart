import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:week15_secure_mobile_development/features/ai/domain/ai_limits.dart';

void main() {
  Uint8List bytes(int length) => Uint8List(length);

  group('AiLimits.validateImage', () {
    test('menerima JPG, PNG, WebP di bawah 4 MB', () {
      expect(AiLimits.validateImage(bytes(100), 'image/jpeg'), isNull);
      expect(AiLimits.validateImage(bytes(100), 'image/png'), isNull);
      expect(AiLimits.validateImage(bytes(100), 'image/webp'), isNull);
    });

    test('menolak berkas kosong', () {
      expect(
        AiLimits.validateImage(Uint8List(0), 'image/png'),
        contains('kosong'),
      );
    });

    test('menolak gambar lebih dari 4 MB', () {
      expect(
        AiLimits.validateImage(bytes(AiLimits.maxMediaBytes + 1), 'image/png'),
        contains('4 MB'),
      );
    });

    test('menolak format selain JPG/PNG/WebP', () {
      expect(
        AiLimits.validateImage(bytes(10), 'image/gif'),
        contains('Format gambar'),
      );
      expect(
        AiLimits.validateImage(bytes(10), 'application/pdf'),
        contains('Format gambar'),
      );
    });
  });

  group('AiLimits.validateAudio', () {
    test('menerima m4a, wav, mp3, dan ogg', () {
      expect(AiLimits.validateAudio(bytes(100), 'audio/mp4'), isNull);
      expect(AiLimits.validateAudio(bytes(100), 'audio/wav'), isNull);
      expect(AiLimits.validateAudio(bytes(100), 'audio/mpeg'), isNull);
      expect(AiLimits.validateAudio(bytes(100), 'audio/ogg'), isNull);
    });

    test('menolak audio kosong, terlalu besar, dan format asing', () {
      expect(
        AiLimits.validateAudio(Uint8List(0), 'audio/wav'),
        contains('kosong'),
      );
      expect(
        AiLimits.validateAudio(bytes(AiLimits.maxMediaBytes + 1), 'audio/wav'),
        contains('4 MB'),
      );
      expect(
        AiLimits.validateAudio(bytes(10), 'video/mp4'),
        contains('Format audio'),
      );
    });
  });
}
