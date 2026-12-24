import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logger aman sesuai Modul Minggu 15 (Langkah 6):
/// - hanya menulis log saat `kDebugMode` aktif;
/// - menyamarkan email, token Bearer, API key, dan parameter rahasia di URL.
class AppLogger {
  AppLogger._();

  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _secretPattern = RegExp(
    r'(Bearer\s+[A-Za-z0-9._-]+|AIza[0-9A-Za-z_-]{10,}|sk-[A-Za-z0-9]{10,})',
    caseSensitive: false,
  );
  static final RegExp _querySecretPattern = RegExp(
    r'([?&](?:token|key|api_key|secret|auth)=)[^&\s]+',
    caseSensitive: false,
  );

  /// Menyamarkan nilai sensitif sebelum dicatat atau ditampilkan.
  static String redact(String message) {
    return message
        .replaceAll(_emailPattern, '[REDACTED_EMAIL]')
        .replaceAll(_secretPattern, '[REDACTED_SECRET]')
        .replaceAllMapped(
          _querySecretPattern,
          (match) => '${match.group(1)}[REDACTED]',
        );
  }

  /// Mencatat event diagnostik hanya pada mode debug dengan isi yang sudah disamarkan.
  static void log(String event, {String name = 'app.security'}) {
    if (!kDebugMode) return;
    developer.log(redact(event), name: name);
  }
}
