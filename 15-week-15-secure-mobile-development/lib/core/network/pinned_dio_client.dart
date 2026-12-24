import 'package:dio/dio.dart';

import 'pinned_dio_client_stub.dart'
    if (dart.library.io) 'pinned_dio_client_io.dart'
    as platform;

/// Memastikan origin menggunakan HTTPS (menolak cleartext HTTP), kecuali
/// loopback lokal saat mode debug/pengujian jika diizinkan.
Uri validateHttpsOrigin(String rawUrl, {bool allowLoopbackInDebug = false}) {
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw ArgumentError.value(rawUrl, 'rawUrl', 'URL origin tidak valid');
  }
  final scheme = uri.scheme.toLowerCase();
  if (scheme == 'https') {
    return uri;
  }
  final isLoopback = uri.host == 'localhost' || uri.host == '127.0.0.1';
  if (allowLoopbackInDebug && scheme == 'http' && isLoopback) {
    return uri;
  }
  throw ArgumentError.value(
    rawUrl,
    'rawUrl',
    'Cleartext HTTP ditolak: wajib menggunakan HTTPS/TLS',
  );
}

/// Membangun instance [Dio] dengan validasi HTTPS serta certificate pinning
/// (pada platform IO) yang menolak sertifikat asing (`badCertificateCallback = false`)
/// dan menonaktifkan redirect otomatis ke origin lain.
Dio buildPinnedDio({
  required List<int> pinnedCaBytes,
  String baseUrl = 'https://generativelanguage.googleapis.com',
  HttpClientAdapter? adapter,
}) {
  validateHttpsOrigin(baseUrl);

  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      followRedirects: false,
      headers: const <String, dynamic>{
        'Accept-Encoding': 'gzip, br',
        'Accept': 'application/json',
      },
    ),
  );

  if (adapter != null) {
    dio.httpClientAdapter = adapter;
  } else {
    dio.httpClientAdapter = platform.createPinnedAdapter(pinnedCaBytes);
  }
  return dio;
}
