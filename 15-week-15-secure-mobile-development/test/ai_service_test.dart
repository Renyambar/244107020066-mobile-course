import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:week15_secure_mobile_development/features/ai/data/datasources/ai_service.dart';
import 'package:week15_secure_mobile_development/features/ai/domain/ai_exception.dart';
import 'package:week15_secure_mobile_development/features/ai/domain/entities/chat_message.dart';
import 'package:week15_secure_mobile_development/features/ai/domain/prompts.dart';

import 'support/ai_fakes.dart';

/// HTTP client palsu yang merekam request dan mengembalikan respons skrip.
class _ScriptedClient extends http.BaseClient {
  _ScriptedClient(this.handler);

  final Future<http.StreamedResponse> Function(http.BaseRequest request)
  handler;
  final List<http.BaseRequest> requests = [];
  final List<String> bodies = [];

  int get callCount => requests.length;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    if (request is http.Request) bodies.add(request.body);
    return handler(request);
  }
}

http.StreamedResponse _jsonResponse(String body, {int status = 200}) {
  return http.StreamedResponse(
    Stream.value(utf8.encode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

String _geminiText(String text) => jsonEncode({
  'candidates': [
    {
      'content': {
        'role': 'model',
        'parts': [
          {'text': text},
        ],
      },
    },
  ],
});

String _sseLine(String text) => 'data: ${_geminiText(text)}\n\n';

http.StreamedResponse _sseResponse(List<List<int>> chunks, {int status = 200}) {
  return http.StreamedResponse(Stream.fromIterable(chunks), status);
}

Map<String, dynamic> _decodedBody(_ScriptedClient client, [int index = 0]) {
  return jsonDecode(client.bodies[index]) as Map<String, dynamic>;
}

AiService _service({
  required _ScriptedClient client,
  InMemoryKeyValueStore? store,
  String? apiBase,
  String? model,
  DateTime Function()? now,
  bool withKey = true,
}) {
  final keyStore = store ?? InMemoryKeyValueStore();
  if (withKey && !keyStore.values.containsKey(AiService.apiKeyStorageKey)) {
    keyStore.values[AiService.apiKeyStorageKey] = 'kunci-uji-1234567890';
  }
  return AiService(
    client: client,
    store: keyStore,
    apiBase: apiBase,
    model: model,
    now: now ?? () => DateTime(2026, 12, 23),
  );
}

Matcher _throwsAi(AiErrorKind kind, {String? messageContains}) {
  final matcher = isA<AiException>().having((e) => e.kind, 'kind', kind);
  if (messageContains == null) return throwsA(matcher);
  return throwsA(
    allOf(
      matcher,
      isA<AiException>().having(
        (e) => e.message,
        'message',
        contains(messageContains),
      ),
    ),
  );
}

void main() {
  group('penyimpanan API key', () {
    test('menyimpan key yang sudah di-trim dan menghapusnya', () async {
      final store = InMemoryKeyValueStore();
      final client = _ScriptedClient((_) async => _jsonResponse('{}'));
      final service = _service(client: client, store: store, withKey: false);

      expect(await service.hasApiKey(), isFalse);

      await service.saveApiKey('  kunci-rahasia-123  ');

      expect(await service.hasApiKey(), isTrue);
      expect(store.values[AiService.apiKeyStorageKey], 'kunci-rahasia-123');

      await service.clearApiKey();

      expect(await service.hasApiKey(), isFalse);
      expect(store.values.containsKey(AiService.apiKeyStorageKey), isFalse);
      expect(client.callCount, 0);
    });

    test('menolak API key kosong atau hanya spasi', () async {
      final store = InMemoryKeyValueStore();
      final service = _service(
        client: _ScriptedClient((_) async => _jsonResponse('{}')),
        store: store,
        withKey: false,
      );

      await expectLater(
        service.saveApiKey('   '),
        _throwsAi(
          AiErrorKind.invalidKey,
          messageContains: 'tidak boleh kosong',
        ),
      );
      expect(store.values.containsKey(AiService.apiKeyStorageKey), isFalse);
    });

    test('key berisi spasi saja dianggap belum diatur', () async {
      final store = InMemoryKeyValueStore();
      store.values[AiService.apiKeyStorageKey] = '   ';
      final service = _service(
        client: _ScriptedClient((_) async => _jsonResponse('{}')),
        store: store,
      );

      expect(await service.hasApiKey(), isFalse);
      await expectLater(
        service.ask('Halo'),
        _throwsAi(AiErrorKind.missingKey, messageContains: 'belum diatur'),
      );
    });
  });

  group('AiService.ask (non-streaming)', () {
    test('mengirim request yang benar dan mengembalikan teks', () async {
      final store = InMemoryKeyValueStore();
      final client = _ScriptedClient(
        (_) async =>
            _jsonResponse(_geminiText('Tips belajar: mulai dari satu topik.')),
      );
      final service = _service(
        client: client,
        store: store,
        apiBase: 'https://contoh.test/v1beta/',
        model: 'model-uji',
      );

      final answer = await service.ask('  Tips belajar fokus?  ');

      expect(answer, 'Tips belajar: mulai dari satu topik.');
      expect(client.callCount, 1);
      final request = client.requests.single;
      expect(request.method, 'POST');
      expect(
        request.url.toString(),
        'https://contoh.test/v1beta/models/model-uji:generateContent',
      );
      expect(request.url.queryParameters, isEmpty);
      expect(request.headers['x-goog-api-key'], 'kunci-uji-1234567890');
      expect(request.headers['content-type'], startsWith('application/json'));

      final body = _decodedBody(client);
      expect(body['systemInstruction']['parts'][0]['text'], AiPrompts.system);
      expect(body['contents'], [
        {
          'role': 'user',
          'parts': [
            {'text': 'Tips belajar fokus?'},
          ],
        },
      ]);
      expect(
        body['generationConfig']['maxOutputTokens'],
        AiService.maxOutputTokens,
      );
      expect(jsonDecode(store.values[AiService.dailyUsageStorageKey]!), {
        'date': '2026-12-23',
        'count': 1,
      });
    });

    test('memakai base URL dan model default Gemini yang aktif', () async {
      final client = _ScriptedClient(
        (_) async => _jsonResponse(_geminiText('Halo')),
      );
      final service = _service(client: client);

      await service.ask('Halo');

      final url = client.requests.single.url;
      expect(url.host, 'generativelanguage.googleapis.com');
      expect(url.path, '/v1beta/models/gemini-2.5-flash:generateContent');
    });

    test('menolak pertanyaan kosong tanpa memanggil jaringan', () async {
      final client = _ScriptedClient((_) async => _jsonResponse('{}'));
      final service = _service(client: client);

      await expectLater(
        service.ask('   '),
        _throwsAi(
          AiErrorKind.invalidInput,
          messageContains: 'Tulis pertanyaan',
        ),
      );
      expect(client.callCount, 0);
    });

    test(
      'tanpa API key melempar missingKey tanpa memanggil jaringan',
      () async {
        final client = _ScriptedClient((_) async => _jsonResponse('{}'));
        final service = _service(client: client, withKey: false);

        await expectLater(
          service.ask('Halo'),
          _throwsAi(AiErrorKind.missingKey),
        );
        expect(client.callCount, 0);
      },
    );

    test(
      'menggabungkan beberapa part teks dan mengabaikan part non-teks',
      () async {
        final client = _ScriptedClient(
          (_) async => _jsonResponse(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'Baris satu. '},
                      {'thought': true},
                      {'text': 'Baris dua.'},
                    ],
                  },
                },
              ],
            }),
          ),
        );
        final service = _service(client: client);

        expect(await service.ask('Halo'), 'Baris satu. Baris dua.');
      },
    );

    test('memetakan status HTTP ke jenis error yang tepat', () async {
      final cases = <int, AiErrorKind>{
        400: AiErrorKind.invalidResponse,
        401: AiErrorKind.invalidKey,
        403: AiErrorKind.invalidKey,
        404: AiErrorKind.invalidResponse,
        429: AiErrorKind.rateLimited,
        500: AiErrorKind.server,
        503: AiErrorKind.server,
        418: AiErrorKind.unknown,
      };
      for (final entry in cases.entries) {
        final client = _ScriptedClient(
          (_) async => _jsonResponse(
            '{"error":{"code":${entry.key}}}',
            status: entry.key,
          ),
        );
        final service = _service(client: client);

        await expectLater(
          service.ask('Halo'),
          _throwsAi(entry.value),
          reason: 'status ${entry.key}',
        );
      }
    });

    test('badan error API_KEY_INVALID dipetakan ke invalidKey', () async {
      final client = _ScriptedClient(
        (_) async => _jsonResponse(
          '{"error":{"code":400,"message":"API key not valid. API_KEY_INVALID"}}',
          status: 400,
        ),
      );
      final service = _service(client: client);

      await expectLater(service.ask('Halo'), _throwsAi(AiErrorKind.invalidKey));
    });

    test('request gagal tidak menambah kuota harian', () async {
      final store = InMemoryKeyValueStore();
      final client = _ScriptedClient(
        (_) async => _jsonResponse('{"error":{"code":500}}', status: 500),
      );
      final service = _service(client: client, store: store);

      await expectLater(service.ask('Halo'), _throwsAi(AiErrorKind.server));

      expect(store.values.containsKey(AiService.dailyUsageStorageKey), isFalse);
    });

    test(
      'respons dengan error di dalam body 200 dipetakan dengan benar',
      () async {
        Future<AiErrorKind> kindFor(Map<String, dynamic> error) async {
          final service = _service(
            client: _ScriptedClient(
              (_) async => _jsonResponse(jsonEncode({'error': error})),
            ),
          );
          try {
            await service.ask('Halo');
            fail('seharusnya melempar AiException');
          } on AiException catch (e) {
            return e.kind;
          }
        }

        expect(
          await kindFor({'code': 429, 'status': 'RESOURCE_EXHAUSTED'}),
          AiErrorKind.rateLimited,
        );
        expect(
          await kindFor({'code': 401, 'status': 'UNAUTHENTICATED'}),
          AiErrorKind.invalidKey,
        );
        expect(
          await kindFor({'code': 403, 'status': 'PERMISSION_DENIED'}),
          AiErrorKind.invalidKey,
        );
        expect(
          await kindFor({'code': 500, 'status': 'INTERNAL'}),
          AiErrorKind.invalidResponse,
        );
      },
    );

    test('JSON rusak dipetakan ke invalidResponse', () async {
      final service = _service(
        client: _ScriptedClient((_) async => _jsonResponse('bukan json')),
      );

      await expectLater(
        service.ask('Halo'),
        _throwsAi(
          AiErrorKind.invalidResponse,
          messageContains: 'tidak dapat dibaca',
        ),
      );
    });

    test('candidates kosong dipetakan ke emptyResponse', () async {
      final service = _service(
        client: _ScriptedClient(
          (_) async => _jsonResponse(jsonEncode({'candidates': []})),
        ),
      );

      await expectLater(
        service.ask('Halo'),
        _throwsAi(AiErrorKind.emptyResponse),
      );
    });

    test('teks hanya spasi dianggap emptyResponse', () async {
      final service = _service(
        client: _ScriptedClient(
          (_) async => _jsonResponse(_geminiText('   \n ')),
        ),
      );

      await expectLater(
        service.ask('Halo'),
        _throwsAi(AiErrorKind.emptyResponse),
      );
    });

    test('kegagalan transport dipetakan ke network', () async {
      final service = _service(
        client: _ScriptedClient(
          (_) async => throw http.ClientException('koneksi ditolak'),
        ),
      );

      await expectLater(
        service.ask('Halo'),
        _throwsAi(
          AiErrorKind.network,
          messageContains: 'Tidak dapat terhubung',
        ),
      );
    });

    test(
      'TimeoutException dipetakan ke network dengan pesan waktu habis',
      () async {
        final service = _service(
          client: _ScriptedClient(
            (_) async => throw TimeoutException('lambat'),
          ),
        );

        await expectLater(
          service.ask('Halo'),
          _throwsAi(AiErrorKind.network, messageContains: 'terlalu lama'),
        );
      },
    );
  });

  group('AiService.streamAsk (SSE)', () {
    test('mengalirkan potongan teks dan mengirim URL, header, serta body benar', () async {
      final all = utf8.encode(
        ': komentar keep-alive\n\n'
        'event: message\n'
        '${_sseLine('Halo ')}'
        '${_sseLine('dari ')}'
        '${_sseLine('AI âœ¨')}'
        'data: [DONE]\n\n',
      );
      // Potong per 7 byte agar karakter multi-byte UTF-8 terbelah antar chunk.
      final chunks = <List<int>>[
        for (var i = 0; i < all.length; i += 7)
          all.sublist(i, i + 7 > all.length ? all.length : i + 7),
      ];
      final store = InMemoryKeyValueStore();
      final client = _ScriptedClient((_) async => _sseResponse(chunks));
      final service = _service(client: client, store: store);

      final history = [
        userMessage('Pertanyaan lama satu'),
        ChatMessage(
          id: 'a1',
          role: ChatRole.assistant,
          text: 'Jawaban lama satu',
          createdAt: DateTime(2026, 12, 23, 9, 1),
        ),
        ChatMessage(
          id: 'a2',
          role: ChatRole.assistant,
          text: 'Jawaban fallback',
          createdAt: DateTime(2026, 12, 23, 9, 2),
          isFallback: true,
        ),
        ChatMessage(
          id: 'a3',
          role: ChatRole.assistant,
          text: '',
          createdAt: DateTime(2026, 12, 23, 9, 3),
          pendingLabel: 'Memproses...',
        ),
        userMessage('   '),
      ];

      final chunksOut = await service
          .streamAsk(prompt: '  Jelaskan ringkasan  ', history: history)
          .toList();

      expect(chunksOut, ['Halo ', 'dari ', 'AI âœ¨']);
      final request = client.requests.single;
      expect(
        request.url.toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse',
      );
      expect(request.headers['x-goog-api-key'], 'kunci-uji-1234567890');
      final body = _decodedBody(client);
      expect(body['systemInstruction']['parts'][0]['text'], AiPrompts.system);
      expect(body['contents'], [
        {
          'role': 'user',
          'parts': [
            {'text': 'Pertanyaan lama satu'},
          ],
        },
        {
          'role': 'model',
          'parts': [
            {'text': 'Jawaban lama satu'},
          ],
        },
        {
          'role': 'user',
          'parts': [
            {'text': 'Jelaskan ringkasan'},
          ],
        },
      ]);
      expect(jsonDecode(store.values[AiService.dailyUsageStorageKey]!), {
        'date': '2026-12-23',
        'count': 1,
      });
    });

    test('membatasi riwayat maksimal 6 pesan terakhir yang valid', () async {
      final client = _ScriptedClient(
        (_) async => _sseResponse([utf8.encode(_sseLine('Siap'))]),
      );
      final service = _service(client: client);
      final history = [
        for (var i = 0; i < 9; i++)
          ChatMessage(
            id: 'm$i',
            role: i.isEven ? ChatRole.user : ChatRole.assistant,
            text: 'Pesan $i',
            createdAt: DateTime(2026, 12, 23, 9, i),
          ),
      ];

      await service.streamAsk(prompt: 'Terakhir', history: history).toList();

      final contents = _decodedBody(client)['contents'] as List;
      expect(contents, hasLength(7)); // 6 riwayat + prompt baru
      expect(contents.take(6).map((c) => c['parts'][0]['text']).toList(), [
        'Pesan 3',
        'Pesan 4',
        'Pesan 5',
        'Pesan 6',
        'Pesan 7',
        'Pesan 8',
      ]);
      expect(contents.last['parts'][0]['text'], 'Terakhir');
    });

    test('baris kosong, komentar, dan [DONE] diabaikan', () async {
      final client = _ScriptedClient(
        (_) async => _sseResponse([
          utf8.encode('\n\n: ping\ndata:\ndata: [DONE]\n\n'),
          utf8.encode('data: ${_geminiText('Jawaban ')}\n\n'),
          utf8.encode(_sseLine('lengkap')),
        ]),
      );
      final service = _service(client: client);

      final out = await service.streamAsk(prompt: 'Halo').toList();

      expect(out, ['Jawaban ', 'lengkap']);
    });

    test('menolak prompt kosong dan API key yang belum diatur', () async {
      final client = _ScriptedClient(
        (_) async => _sseResponse([utf8.encode(_sseLine('x'))]),
      );
      final service = _service(client: client, withKey: false);

      await expectLater(
        service.streamAsk(prompt: '  ').toList(),
        _throwsAi(AiErrorKind.invalidInput),
      );
      await expectLater(
        service.streamAsk(prompt: 'Halo').toList(),
        _throwsAi(AiErrorKind.missingKey),
      );
      expect(client.callCount, 0);
    });

    test(
      'status HTTP non-200 pada stream dipetakan tanpa menambah kuota',
      () async {
        final store = InMemoryKeyValueStore();
        final service = _service(
          client: _ScriptedClient(
            (_) async => _sseResponse([
              utf8.encode('{"error":{"message":"overloaded"}}'),
            ], status: 503),
          ),
          store: store,
        );

        await expectLater(
          service.streamAsk(prompt: 'Halo').toList(),
          _throwsAi(AiErrorKind.server),
        );
        expect(
          store.values.containsKey(AiService.dailyUsageStorageKey),
          isFalse,
        );
      },
    );

    test('JSON streaming rusak dipetakan ke invalidResponse', () async {
      final service = _service(
        client: _ScriptedClient(
          (_) async => _sseResponse([utf8.encode('data: {rusak\n\n')]),
        ),
      );

      await expectLater(
        service.streamAsk(prompt: 'Halo').toList(),
        _throwsAi(AiErrorKind.invalidResponse),
      );
    });

    test('stream tanpa potongan teks dipetakan ke emptyResponse', () async {
      final service = _service(
        client: _ScriptedClient(
          (_) async => _sseResponse([
            utf8.encode('data: {"candidates":[]}\n\ndata: [DONE]\n\n'),
          ]),
        ),
      );

      await expectLater(
        service.streamAsk(prompt: 'Halo').toList(),
        _throwsAi(AiErrorKind.emptyResponse),
      );
    });

    test('error jaringan di tengah stream dipetakan ke network', () async {
      final controller = StreamController<List<int>>();
      final service = _service(
        client: _ScriptedClient(
          (_) async => http.StreamedResponse(controller.stream, 200),
        ),
      );

      final future = service.streamAsk(prompt: 'Halo').toList();
      controller.add(utf8.encode(_sseLine('Halo')));
      controller.addError(http.ClientException('putus'));
      await controller.close();

      await expectLater(future, _throwsAi(AiErrorKind.network));
    });
  });

  group('kuota harian lokal', () {
    test('mengizinkan 20 permintaan lalu menolak permintaan ke-21', () async {
      var clock = DateTime(2026, 12, 23, 10);
      final store = InMemoryKeyValueStore();
      final client = _ScriptedClient(
        (_) async => _jsonResponse(_geminiText('Jawaban')),
      );
      final service = _service(client: client, store: store, now: () => clock);

      for (var i = 0; i < AiService.dailyRequestLimit; i++) {
        expect(await service.ask('Pertanyaan $i'), 'Jawaban');
      }
      expect(client.callCount, 20);

      await expectLater(
        service.ask('Pertanyaan ke-21'),
        _throwsAi(AiErrorKind.quota, messageContains: '20 permintaan'),
      );
      await expectLater(
        service.streamAsk(prompt: 'Stream ke-21').toList(),
        _throwsAi(AiErrorKind.quota),
      );
      await expectLater(
        service.recognizeText(Uint8List.fromList([1, 2, 3]), 'image/png'),
        _throwsAi(AiErrorKind.quota),
      );
      expect(client.callCount, 20);
    });

    test('kuota kembali penuh saat tanggal berganti', () async {
      var clock = DateTime(2026, 12, 23, 23, 59);
      final store = InMemoryKeyValueStore();
      store.values[AiService.dailyUsageStorageKey] = jsonEncode({
        'date': '2026-12-23',
        'count': AiService.dailyRequestLimit,
      });
      final client = _ScriptedClient(
        (_) async => _jsonResponse(_geminiText('Jawaban baru')),
      );
      final service = _service(client: client, store: store, now: () => clock);

      await expectLater(
        service.ask('Masih hari ini'),
        _throwsAi(AiErrorKind.quota),
      );

      clock = DateTime(2026, 12, 24, 0, 1);
      expect(await service.ask('Besok'), 'Jawaban baru');
      expect(jsonDecode(store.values[AiService.dailyUsageStorageKey]!), {
        'date': '2026-12-24',
        'count': 1,
      });
    });

    test('data pemakaian rusak dianggap nol pemakaian', () async {
      final store = InMemoryKeyValueStore();
      store.values[AiService.dailyUsageStorageKey] = '{bukan json';
      final service = _service(
        client: _ScriptedClient((_) async => _jsonResponse(_geminiText('Oke'))),
        store: store,
      );

      expect(await service.ask('Halo'), 'Oke');
      expect(jsonDecode(store.values[AiService.dailyUsageStorageKey]!), {
        'date': '2026-12-23',
        'count': 1,
      });
    });
  });

  group('media: OCR, deskripsi gambar, Speech-to-Text', () {
    final imageBytes = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);

    test(
      'recognizeText mengirim inline_data base64 dan instruksi OCR',
      () async {
        final client = _ScriptedClient(
          (_) async =>
              _jsonResponse(_geminiText('  Judul Pengumuman\nIsi teks  ')),
        );
        final service = _service(client: client);

        final text = await service.recognizeText(imageBytes, 'image/png');

        expect(text, 'Judul Pengumuman\nIsi teks');
        final body = _decodedBody(client);
        final parts = body['contents'][0]['parts'] as List;
        expect(parts[0]['inline_data']['mime_type'], 'image/png');
        expect(parts[0]['inline_data']['data'], base64Encode(imageBytes));
        expect(parts[1]['text'], AiPrompts.ocrInstruction);
        expect(body['contents'][0]['role'], 'user');
      },
    );

    test('describeImage memakai instruksi deskripsi gambar', () async {
      final client = _ScriptedClient(
        (_) async =>
            _jsonResponse(_geminiText('Gambar memperlihatkan papan tulis.')),
      );
      final service = _service(client: client);

      final text = await service.describeImage(imageBytes, 'image/jpeg');

      expect(text, 'Gambar memperlihatkan papan tulis.');
      final parts = _decodedBody(client)['contents'][0]['parts'] as List;
      expect(parts[0]['inline_data']['mime_type'], 'image/jpeg');
      expect(parts[1]['text'], AiPrompts.describeInstruction);
    });

    test('speechToText memakai instruksi transkripsi audio', () async {
      final audioBytes = Uint8List.fromList([82, 73, 70, 70, 9, 8, 7]);
      final client = _ScriptedClient(
        (_) async => _jsonResponse(_geminiText('Catat tugas minggu depan.')),
      );
      final service = _service(client: client);

      final text = await service.speechToText(audioBytes, 'audio/wav');

      expect(text, 'Catat tugas minggu depan.');
      final parts = _decodedBody(client)['contents'][0]['parts'] as List;
      expect(parts[0]['inline_data']['mime_type'], 'audio/wav');
      expect(parts[0]['inline_data']['data'], base64Encode(audioBytes));
      expect(parts[1]['text'], AiPrompts.speechInstruction);
    });

    test(
      'validasi ukuran dan format terjadi sebelum memanggil jaringan',
      () async {
        final client = _ScriptedClient(
          (_) async => _jsonResponse(_geminiText('tidak dipakai')),
        );
        final service = _service(client: client);

        await expectLater(
          service.recognizeText(Uint8List(0), 'image/png'),
          _throwsAi(AiErrorKind.invalidInput),
        );
        await expectLater(
          service.recognizeText(Uint8List(4 * 1024 * 1024 + 1), 'image/png'),
          _throwsAi(AiErrorKind.payloadTooLarge, messageContains: '4 MB'),
        );
        await expectLater(
          service.recognizeText(imageBytes, 'image/gif'),
          _throwsAi(AiErrorKind.unsupportedMedia, messageContains: 'Format'),
        );
        await expectLater(
          service.speechToText(Uint8List(0), 'audio/wav'),
          _throwsAi(AiErrorKind.invalidInput),
        );
        await expectLater(
          service.speechToText(Uint8List(4 * 1024 * 1024 + 1), 'audio/wav'),
          _throwsAi(AiErrorKind.payloadTooLarge),
        );
        await expectLater(
          service.speechToText(
            Uint8List.fromList([82, 73, 70, 70]),
            'video/mp4',
          ),
          _throwsAi(AiErrorKind.unsupportedMedia),
        );
        expect(client.callCount, 0);
      },
    );

    test('respons media kosong dipetakan ke emptyResponse', () async {
      final service = _service(
        client: _ScriptedClient((_) async => _jsonResponse(_geminiText('  '))),
      );

      await expectLater(
        service.describeImage(imageBytes, 'image/png'),
        _throwsAi(
          AiErrorKind.emptyResponse,
          messageContains: 'tidak mengembalikan teks',
        ),
      );
    });
  });
}
