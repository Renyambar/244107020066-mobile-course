import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// Adapter Dio dengan `SecurityContext(withTrustedRoots: false)` untuk
/// membatasi CA yang dipercaya pada [pinnedCaBytes] dan menolak sertifikat lain.
HttpClientAdapter createPinnedAdapter(List<int> pinnedCaBytes) {
  final context = SecurityContext(withTrustedRoots: false);
  if (pinnedCaBytes.isNotEmpty) {
    context.setTrustedCertificatesBytes(pinnedCaBytes);
  }

  return IOHttpClientAdapter(
    createHttpClient: () {
      final client = HttpClient(context: context);
      client.badCertificateCallback = (_, _, _) => false;
      return client;
    },
  );
}
