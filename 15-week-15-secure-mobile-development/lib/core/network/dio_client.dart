import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'pinned_dio_client.dart';

/// Strategi caching jaringan sesuai modul Minggu 11 (Langkah 6).
enum CachePolicy { cacheFirst, networkFirst, staleWhileRevalidate, cacheOnly }

class CacheEntry {
  CacheEntry({required this.data, required this.storedAt});

  final dynamic data;
  final DateTime storedAt;

  bool isFresh(Duration maxAge) =>
      DateTime.now().difference(storedAt) <= maxAge;
}

/// Penyimpanan cache sederhana di memori untuk respons HTTP Dio.
class SwrCacheStore {
  final Map<String, CacheEntry> _entries = <String, CacheEntry>{};

  CacheEntry? read(String key) => _entries[key];

  void write(String key, dynamic data) {
    _entries[key] = CacheEntry(data: data, storedAt: DateTime.now());
  }

  void clear() => _entries.clear();

  int get length => _entries.length;
}

/// Interceptor retry dengan exponential backoff untuk request Dio yang gagal
/// karena timeout atau error server sementara (5xx).
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required this.dio,
    this.retries = 3,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 5),
    ],
    this.onRetry,
    this.delayFn = _defaultDelay,
  });

  final Dio dio;
  final int retries;
  final List<Duration> retryDelays;
  final void Function(int attempt, DioException err)? onRetry;
  final Future<void> Function(Duration duration) delayFn;

  static Future<void> _defaultDelay(Duration d) => Future<void>.delayed(d);

  static const _retryAttemptKey = 'swr_retry_attempt';

  bool _shouldRetry(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return true;
    }
    final status = err.response?.statusCode ?? 0;
    return status >= 500 && status < 600;
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra[_retryAttemptKey] as int?) ?? 0;
    if (attempt >= retries || !_shouldRetry(err)) {
      handler.next(err);
      return;
    }

    final delay = attempt < retryDelays.length
        ? retryDelays[attempt]
        : retryDelays.last;
    onRetry?.call(attempt + 1, err);
    await delayFn(delay);

    final options = err.requestOptions;
    options.extra[_retryAttemptKey] = attempt + 1;
    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (nextErr) {
      handler.next(nextErr);
    }
  }
}

/// Membuat instance [Dio] teroptimasi dengan timeout, header kompresi
/// `Accept-Encoding: gzip, br`, dan [RetryInterceptor].
Dio createOptimizedDio({
  String baseUrl = 'https://jsonplaceholder.typicode.com',
  List<Duration> retryDelays = const [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 5),
  ],
  void Function(int attempt, DioException err)? onRetry,
  HttpClientAdapter? adapter,
}) {
  validateHttpsOrigin(baseUrl, allowLoopbackInDebug: kDebugMode);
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
  }
  dio.interceptors.add(
    RetryInterceptor(
      dio: dio,
      retries: 3,
      retryDelays: retryDelays,
      onRetry: onRetry,
    ),
  );
  return dio;
}
