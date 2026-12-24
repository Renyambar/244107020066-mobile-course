import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../../../core/network/pinned_dio_client.dart';

import '../../domain/ai_exception.dart';
import '../../domain/ai_limits.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/prompts.dart';

/// Kontrak penyimpanan rahasia agar mudah diuji dengan memori palsu.
abstract interface class KeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Implementasi penyimpanan rahasia memakai `flutter_secure_storage`
/// dengan `EncryptedSharedPreferences` aktif pada Android.
class SecureKeyValueStore implements KeyValueStore {
  const SecureKeyValueStore([
    this._storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Layanan AI: HTTP ke Gemini API + penyimpanan kunci di secure storage.
///
/// Ini adalah pengembangan dari `AiService` contoh modul Minggu 10:
/// - API key dikirim lewat header `x-goog-api-key`, bukan query string URL;
/// - chat memakai Server-Sent Events (`streamGenerateContent?alt=sse`);
/// - tersedia OCR, deskripsi gambar, dan transkripsi audio;
/// - ada batas 20 permintaan/hari yang dihitung lokal per perangkat;
/// - seluruh kegagalan dipetakan ke [AiException] berbahasa Indonesia.
class AiService {
  AiService({
    http.Client? client,
    KeyValueStore? store,
    String? apiBase,
    String? model,
    DateTime Function()? now,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _store = store ?? const SecureKeyValueStore(),
       _apiBase = _trimSlash(
         validateHttpsOrigin(
           apiBase ?? defaultApiBase,
           allowLoopbackInDebug: kDebugMode,
         ).toString(),
       ),
       model = model ?? defaultModel,
       _now = now ?? DateTime.now;

  /// Alamat dasar dapat diganti lewat `--dart-define=GEMINI_API_BASE=...`
  /// (dipakai untuk server fixture saat dokumentasi/test, bukan kunci rahasia).
  static const String defaultApiBase = String.fromEnvironment(
    'GEMINI_API_BASE',
    defaultValue: 'https://generativelanguage.googleapis.com/v1beta',
  );

  /// Contoh modul memakai `gemini-pro`; model itu sudah pensiun sehingga
  /// default aplikasi memakai model Gemini yang masih aktif dan dapat diganti
  /// lewat `--dart-define=GEMINI_MODEL=...`.
  static const String defaultModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  static const String apiKeyStorageKey = 'ai_api_key';
  static const String dailyUsageStorageKey = 'ai_daily_usage';
  static const Duration requestTimeout = Duration(seconds: 25);
  static const Duration streamIdleTimeout = Duration(seconds: 20);
  static const int maxOutputTokens = 512;
  static const int dailyRequestLimit = AiLimits.dailyRequestLimit;
  static const int maxHistoryMessages = 6;

  final http.Client _client;
  final bool _ownsClient;
  final KeyValueStore _store;
  final String _apiBase;
  final String model;
  final DateTime Function() _now;

  static String _trimSlash(String value) {
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }

  // -------------------------------------------------------------------------
  // API key (secure storage)
  // -------------------------------------------------------------------------

  Future<String?> _readApiKey() async {
    final value = await _store.read(apiKeyStorageKey);
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Future<String> _requireApiKey() async {
    final key = await _readApiKey();
    if (key == null) {
      throw const AiException(
        AiErrorKind.missingKey,
        'API key belum diatur. Buka ikon kunci di kanan atas untuk '
        'menyimpannya di secure storage perangkat.',
      );
    }
    return key;
  }

  Future<bool> hasApiKey() async => (await _readApiKey()) != null;

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      throw const AiException(
        AiErrorKind.invalidKey,
        'API key tidak boleh kosong.',
      );
    }
    await _store.write(apiKeyStorageKey, trimmed);
  }

  Future<void> clearApiKey() => _store.delete(apiKeyStorageKey);

  // -------------------------------------------------------------------------
  // Kuota harian lokal (biaya)
  // -------------------------------------------------------------------------

  String _todayKey() {
    final now = _now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<int> _usageToday() async {
    final raw = await _store.read(dailyUsageStorageKey);
    if (raw == null || raw.isEmpty) return 0;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> && decoded['date'] == _todayKey()) {
        return (decoded['count'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {
      // Data rusak/format lama dianggap belum ada pemakaian hari ini.
    }
    return 0;
  }

  Future<void> _ensureQuotaAvailable() async {
    final used = await _usageToday();
    if (used >= dailyRequestLimit) {
      throw const AiException(
        AiErrorKind.quota,
        'Batas 20 permintaan AI per hari sudah tercapai. '
        'Coba lagi besok atau gunakan mode offline.',
      );
    }
  }

  Future<void> _recordUsage() async {
    final used = await _usageToday();
    await _store.write(
      dailyUsageStorageKey,
      jsonEncode({'date': _todayKey(), 'count': used + 1}),
    );
  }

  // -------------------------------------------------------------------------
  // Request builder & parser
  // -------------------------------------------------------------------------

  Map<String, String> _headers(String apiKey) => {
    'Content-Type': 'application/json',
    'x-goog-api-key': apiKey,
  };

  List<Map<String, dynamic>> _historyContents(List<ChatMessage> history) {
    final valid = history
        .where(
          (m) =>
              !m.isFallback &&
              !m.isStreaming &&
              m.text.trim().isNotEmpty &&
              m.pendingLabel == null,
        )
        .toList();
    final recent = valid.length > maxHistoryMessages
        ? valid.sublist(valid.length - maxHistoryMessages)
        : valid;
    return recent
        .map(
          (m) => {
            'role': m.role == ChatRole.user ? 'user' : 'model',
            'parts': [
              {'text': m.text},
            ],
          },
        )
        .toList();
  }

  Map<String, dynamic> _chatBody({
    required String prompt,
    List<ChatMessage> history = const [],
  }) {
    return {
      'systemInstruction': {
        'parts': [
          {'text': AiPrompts.system},
        ],
      },
      'contents': [
        ..._historyContents(history),
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'maxOutputTokens': maxOutputTokens,
        'temperature': 0.4,
      },
    };
  }

  Map<String, dynamic> _mediaBody({
    required Uint8List bytes,
    required String mimeType,
    required String instruction,
  }) {
    return {
      'systemInstruction': {
        'parts': [
          {'text': AiPrompts.system},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'inline_data': {
                'mime_type': mimeType,
                'data': base64Encode(bytes),
              },
            },
            {'text': instruction},
          ],
        },
      ],
      'generationConfig': {
        'maxOutputTokens': maxOutputTokens,
        'temperature': 0.2,
      },
    };
  }

  /// Mengambil teks dari satu objek respons Gemini; `null` bila kosong.
  String? _extractText(Object? decoded) {
    if (decoded is! Map<String, dynamic>) return null;

    final error = decoded['error'];
    if (error is Map<String, dynamic>) {
      final code = error['code'];
      final status = '${error['status'] ?? ''}';
      if (status.contains('RESOURCE_EXHAUSTED') || code == 429) {
        throw const AiException(
          AiErrorKind.rateLimited,
          'Kuota layanan AI sedang penuh. Coba lagi beberapa saat lagi.',
        );
      }
      if (status.contains('UNAUTHENTICATED') ||
          status.contains('PERMISSION_DENIED') ||
          code == 401 ||
          code == 403) {
        throw const AiException(
          AiErrorKind.invalidKey,
          'API key ditolak layanan AI. Periksa atau ganti API key di '
          'pengaturan.',
        );
      }
      throw const AiException(
        AiErrorKind.invalidResponse,
        'Layanan AI mengembalikan error. Coba lagi nanti.',
      );
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) return null;
    final first = candidates.first;
    if (first is! Map) return null;
    final content = first['content'];
    if (content is! Map) return null;
    final parts = content['parts'];
    if (parts is! List) return null;

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is Map && part['text'] is String) {
        buffer.write(part['text'] as String);
      }
    }
    final text = buffer.toString();
    return text.trim().isEmpty ? null : text;
  }

  AiException _httpError(int statusCode, String body) {
    if (body.contains('API_KEY_INVALID') ||
        body.contains('API key not valid')) {
      return const AiException(
        AiErrorKind.invalidKey,
        'API key ditolak layanan AI. Periksa atau ganti API key di pengaturan.',
      );
    }
    return switch (statusCode) {
      400 => const AiException(
        AiErrorKind.invalidResponse,
        'Permintaan ditolak layanan AI. Periksa kembali pertanyaanmu.',
      ),
      401 || 403 => const AiException(
        AiErrorKind.invalidKey,
        'API key ditolak layanan AI. Periksa atau ganti API key di pengaturan.',
      ),
      404 => const AiException(
        AiErrorKind.invalidResponse,
        'Model AI tidak ditemukan. Periksa konfigurasi model.',
      ),
      429 => const AiException(
        AiErrorKind.rateLimited,
        'Kuota layanan AI sedang penuh. Coba lagi beberapa saat lagi.',
      ),
      >= 500 => const AiException(
        AiErrorKind.server,
        'Layanan AI sedang sibuk. Coba lagi nanti.',
      ),
      _ => const AiException(
        AiErrorKind.unknown,
        'Terjadi kendala saat memanggil layanan AI.',
      ),
    };
  }

  AiException _transportError(Object error) {
    if (error is AiException) return error;
    if (error is TimeoutException) {
      return const AiException(
        AiErrorKind.network,
        'Koneksi ke layanan AI terlalu lama. Periksa internet lalu coba lagi.',
      );
    }
    return const AiException(
      AiErrorKind.network,
      'Tidak dapat terhubung ke layanan AI. Periksa koneksi internet.',
    );
  }

  // -------------------------------------------------------------------------
  // Chat: non-streaming (ask) & streaming SSE (streamAsk)
  // -------------------------------------------------------------------------

  /// Versi sederhana sesuai modul: kirim satu pertanyaan, terima teks utuh.
  Future<String> ask(String question) async {
    final prompt = question.trim();
    if (prompt.isEmpty) {
      throw const AiException(
        AiErrorKind.invalidInput,
        'Tulis pertanyaan terlebih dahulu.',
      );
    }
    final apiKey = await _requireApiKey();
    await _ensureQuotaAvailable();

    final uri = Uri.parse('$_apiBase/models/$model:generateContent');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: _headers(apiKey),
            body: jsonEncode(_chatBody(prompt: prompt)),
          )
          .timeout(requestTimeout);
    } catch (error) {
      throw _transportError(error);
    }

    if (response.statusCode != 200) {
      throw _httpError(response.statusCode, response.body);
    }
    await _recordUsage();

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AiException(
        AiErrorKind.invalidResponse,
        'Respons AI tidak dapat dibaca.',
      );
    }
    final text = _extractText(decoded);
    if (text == null) {
      throw const AiException(
        AiErrorKind.emptyResponse,
        'AI mengembalikan jawaban kosong.',
      );
    }
    return text;
  }

  /// Streaming balasan memakai Server-Sent Events Gemini.
  Stream<String> streamAsk({
    required String prompt,
    List<ChatMessage> history = const [],
  }) async* {
    final cleanPrompt = prompt.trim();
    if (cleanPrompt.isEmpty) {
      throw const AiException(
        AiErrorKind.invalidInput,
        'Tulis pertanyaan terlebih dahulu.',
      );
    }
    final apiKey = await _requireApiKey();
    await _ensureQuotaAvailable();

    final uri = Uri.parse(
      '$_apiBase/models/$model:streamGenerateContent?alt=sse',
    );
    final request = http.Request('POST', uri)
      ..headers.addAll(_headers(apiKey))
      ..body = jsonEncode(_chatBody(prompt: cleanPrompt, history: history));

    final http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(requestTimeout);
    } catch (error) {
      throw _transportError(error);
    }

    if (response.statusCode != 200) {
      var body = '';
      try {
        body = await response.stream.bytesToString().timeout(requestTimeout);
      } catch (_) {
        // Badan error tidak wajib untuk memetakan status HTTP.
      }
      throw _httpError(response.statusCode, body);
    }
    await _recordUsage();

    var yieldedAny = false;
    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    try {
      await for (final rawLine in lines.timeout(streamIdleTimeout)) {
        final line = rawLine.trim();
        if (line.isEmpty || !line.startsWith('data:')) continue;
        final payload = line.substring(5).trim();
        if (payload.isEmpty || payload == '[DONE]') continue;

        final Object? decoded;
        try {
          decoded = jsonDecode(payload);
        } on FormatException {
          throw const AiException(
            AiErrorKind.invalidResponse,
            'Format respons streaming AI tidak dikenali.',
          );
        }
        final text = _extractText(decoded);
        if (text != null) {
          yieldedAny = true;
          yield text;
        }
      }
    } on AiException {
      rethrow;
    } catch (error) {
      throw _transportError(error);
    }

    if (!yieldedAny) {
      throw const AiException(
        AiErrorKind.emptyResponse,
        'AI mengembalikan jawaban kosong.',
      );
    }
  }

  // -------------------------------------------------------------------------
  // Media: OCR, Image Understanding, Speech-to-Text
  // -------------------------------------------------------------------------

  /// OCR: ekstraksi teks dari gambar.
  Future<String> recognizeText(Uint8List bytes, String mimeType) {
    return _askWithMedia(
      bytes: bytes,
      mimeType: mimeType,
      instruction: AiPrompts.ocrInstruction,
      isAudio: false,
    );
  }

  /// Image Understanding: deskripsi gambar untuk aksesibilitas.
  Future<String> describeImage(Uint8List bytes, String mimeType) {
    return _askWithMedia(
      bytes: bytes,
      mimeType: mimeType,
      instruction: AiPrompts.describeInstruction,
      isAudio: false,
    );
  }

  /// Speech-to-Text: transkripsi audio menjadi teks.
  Future<String> speechToText(Uint8List bytes, String mimeType) {
    return _askWithMedia(
      bytes: bytes,
      mimeType: mimeType,
      instruction: AiPrompts.speechInstruction,
      isAudio: true,
    );
  }

  Future<String> _askWithMedia({
    required Uint8List bytes,
    required String mimeType,
    required String instruction,
    required bool isAudio,
  }) async {
    final error = isAudio
        ? AiLimits.validateAudio(bytes, mimeType)
        : AiLimits.validateImage(bytes, mimeType);
    if (error != null) {
      throw AiException(
        error.contains('4 MB')
            ? AiErrorKind.payloadTooLarge
            : error.contains('Format')
            ? AiErrorKind.unsupportedMedia
            : AiErrorKind.invalidInput,
        error,
      );
    }

    final apiKey = await _requireApiKey();
    await _ensureQuotaAvailable();

    final uri = Uri.parse('$_apiBase/models/$model:generateContent');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: _headers(apiKey),
            body: jsonEncode(
              _mediaBody(
                bytes: bytes,
                mimeType: mimeType,
                instruction: instruction,
              ),
            ),
          )
          .timeout(requestTimeout);
    } catch (error) {
      throw _transportError(error);
    }

    if (response.statusCode != 200) {
      throw _httpError(response.statusCode, response.body);
    }
    await _recordUsage();

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AiException(
        AiErrorKind.invalidResponse,
        'Respons AI tidak dapat dibaca.',
      );
    }
    final text = _extractText(decoded);
    if (text == null) {
      throw const AiException(
        AiErrorKind.emptyResponse,
        'AI tidak mengembalikan teks. Coba lagi.',
      );
    }
    return text.trim();
  }

  /// Menutup HTTP client bila dibuat sendiri oleh [AiService].
  void dispose() {
    if (_ownsClient) _client.close();
  }
}
