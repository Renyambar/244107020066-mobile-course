import 'package:dio/dio.dart';

/// Stub web untuk [createPinnedAdapter]; browser mengelola validasi TLS/CA.
HttpClientAdapter createPinnedAdapter(List<int> pinnedCaBytes) {
  return HttpClientAdapter();
}
