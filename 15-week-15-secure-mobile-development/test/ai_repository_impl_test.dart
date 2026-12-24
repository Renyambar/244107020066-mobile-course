import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:week15_secure_mobile_development/features/ai/data/answer_cache.dart';
import 'package:week15_secure_mobile_development/features/ai/data/datasources/ai_service.dart';
import 'package:week15_secure_mobile_development/features/ai/data/repositories/ai_repository_impl.dart';
import 'package:week15_secure_mobile_development/features/ai/domain/ai_exception.dart';

import 'support/ai_fakes.dart';

const _jsonHeaders = {'content-type': 'application/json; charset=utf-8'};

String _geminiText(String text) => jsonEncode({
  'candidates': [
    {
      'content': {
        'parts': [
          {'text': text},
        ],
      },
    },
  ],
});

String _sseText(String text) => 'data: ${_geminiText(text)}\n\n';

void main() {
  late InMemoryKeyValueStore store;
  late int networkCalls;

  setUp(() {
    store = InMemoryKeyValueStore()
      ..values[AiService.apiKeyStorageKey] = 'kunci-uji-1234567890';
    networkCalls = 0;
  });

  AiRepositoryImpl buildRepository(
    Future<http.Response> Function(http.Request request) handler, {
    AnswerCache? cache,
  }) {
    final client = MockClient((request) {
      networkCalls++;
      return handler(request);
    });
    final service = AiService(
      client: client,
      store: store,
      now: () => DateTime(2026, 12, 23, 10),
    );
    return AiRepositoryImpl(service, cache: cache ?? AnswerCache());
  }

  group('ask', () {
    test(
      'mengembalikan jawaban dan memakai ulang cache untuk prompt setara',
      () async {
        final repo = buildRepository((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final prompt = body['contents'][0]['parts'][0]['text'] as String;
          return http.Response(
            _geminiText('Jawaban untuk $prompt'),
            200,
            headers: _jsonHeaders,
          );
        });

        final first = await repo.ask('  Tips   belajar fokus? ');
        final second = await repo.ask('tips belajar fokus?');

        expect(first, 'Jawaban untuk Tips   belajar fokus?');
        expect(second, first);
        expect(networkCalls, 1);
      },
    );

    test('kegagalan tidak disimpan ke cache', () async {
      var shouldFail = true;
      final repo = buildRepository((request) async {
        if (shouldFail) {
          return http.Response(
            '{"error":{"code":500}}',
            500,
            headers: _jsonHeaders,
          );
        }
        return http.Response(
          _geminiText('Berhasil di percobaan kedua'),
          200,
          headers: _jsonHeaders,
        );
      });

      await expectLater(
        repo.ask('Halo'),
        throwsA(
          isA<AiException>().having((e) => e.kind, 'kind', AiErrorKind.server),
        ),
      );

      shouldFail = false;
      expect(await repo.ask('Halo'), 'Berhasil di percobaan kedua');
      expect(networkCalls, 2);
    });
  });

  group('streamAnswer', () {
    test('mengalirkan potongan dan menyimpan hasil utuh ke cache', () async {
      final repo = buildRepository((request) async {
        return http.Response(
          '${_sseText('Halo ')}${_sseText('dunia')}',
          200,
          headers: _jsonHeaders,
        );
      });

      final first = await repo.streamAnswer(prompt: 'Sapa aku').toList();
      final second = await repo.streamAnswer(prompt: '  sapa   AKU ').toList();

      expect(first, ['Halo ', 'dunia']);
      expect(second, ['Halo dunia']);
      expect(networkCalls, 1);
    });

    test('tidak memakai cache bila ada riwayat percakapan', () async {
      final repo = buildRepository((request) async {
        return http.Response(
          _sseText('Jawaban baru'),
          200,
          headers: _jsonHeaders,
        );
      });

      await repo.streamAnswer(prompt: 'Lanjutkan').toList();
      final withHistory = await repo
          .streamAnswer(
            prompt: 'Lanjutkan',
            history: [userMessage('Sebelumnya')],
          )
          .toList();

      expect(withHistory, ['Jawaban baru']);
      expect(networkCalls, 2);
    });

    test('jawaban kosong melempar emptyResponse dan tidak di-cache', () async {
      var empty = true;
      final repo = buildRepository((request) async {
        return http.Response(
          empty ? 'data: {"candidates":[]}\n\n' : _sseText('Terisi'),
          200,
          headers: _jsonHeaders,
        );
      });

      await expectLater(
        repo.streamAnswer(prompt: 'Halo').toList(),
        throwsA(
          isA<AiException>().having(
            (e) => e.kind,
            'kind',
            AiErrorKind.emptyResponse,
          ),
        ),
      );

      empty = false;
      expect(await repo.streamAnswer(prompt: 'Halo').toList(), ['Terisi']);
      expect(networkCalls, 2);
    });

    test('error jaringan tidak disimpan ke cache', () async {
      var fail = true;
      final cache = AnswerCache();
      final repo = buildRepository((request) async {
        if (fail) throw http.ClientException('putus');
        return http.Response(_sseText('Pulih'), 200, headers: _jsonHeaders);
      }, cache: cache);

      await expectLater(
        repo.streamAnswer(prompt: 'Halo').toList(),
        throwsA(
          isA<AiException>().having((e) => e.kind, 'kind', AiErrorKind.network),
        ),
      );
      expect(cache.length, 0);

      fail = false;
      expect(await repo.streamAnswer(prompt: 'Halo').toList(), ['Pulih']);
      expect(networkCalls, 2);
      expect(cache.length, 1);
    });
  });

  group('delegasi API key dan media', () {
    test('status, simpan, dan hapus API key memakai store yang sama', () async {
      store.values.remove(AiService.apiKeyStorageKey);
      final repo = buildRepository(
        (request) async =>
            http.Response(_geminiText('x'), 200, headers: _jsonHeaders),
      );

      expect(await repo.hasApiKey(), isFalse);

      await repo.saveApiKey('  kunci-baru-12345  ');
      expect(await repo.hasApiKey(), isTrue);
      expect(store.values[AiService.apiKeyStorageKey], 'kunci-baru-12345');

      await repo.clearApiKey();
      expect(await repo.hasApiKey(), isFalse);
    });

    test('extractText, describeImage, dan transcribeAudio mengembalikan teks ter-trim', () async {
      final repo = buildRepository((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final instruction = body['contents'][0]['parts'][1]['text'] as String;
        return http.Response(
          _geminiText('  Hasil: $instruction  '),
          200,
          headers: _jsonHeaders,
        );
      });

      final image = Uint8List.fromList([1, 2, 3]);
      final audio = Uint8List.fromList([4, 5, 6]);

      expect(
        await repo.extractText(bytes: image, mimeType: 'image/png'),
        startsWith('Hasil: Ekstrak seluruh teks'),
      );
      expect(
        await repo.describeImage(bytes: image, mimeType: 'image/png'),
        startsWith('Hasil: Deskripsikan isi gambar'),
      );
      expect(
        await repo.transcribeAudio(bytes: audio, mimeType: 'audio/wav'),
        startsWith('Hasil: Transkripsikan ucapan'),
      );
      expect(networkCalls, 3);
    });
  });
}
