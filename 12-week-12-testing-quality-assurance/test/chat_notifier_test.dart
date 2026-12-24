import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/app/ai_dependencies.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/ai_exception.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/entities/chat_message.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/local_fallback.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/privacy_guard.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/clear_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/has_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/save_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/send_ai_message.dart';
import 'package:week12_testing_quality_assurance/features/ai/presentation/providers/ai_providers.dart';

import 'support/ai_fakes.dart';

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late FakeAiRepository repo;
  late ProviderContainer container;

  ProviderContainer createContainer() {
    final c = ProviderContainer(
      overrides: [
        sendAiMessageProvider.overrideWithValue(SendAiMessage(repo)),
        hasApiKeyProvider.overrideWithValue(HasApiKey(repo)),
        saveApiKeyProvider.overrideWithValue(SaveApiKey(repo)),
        clearApiKeyProvider.overrideWithValue(ClearApiKey(repo)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  ChatState state() => container.read(chatProvider);
  ChatNotifier notifier() => container.read(chatProvider.notifier);

  setUp(() {
    repo = FakeAiRepository(answer: 'Jawaban palsu');
    container = createContainer();
  });

  group('ChatNotifier.send', () {
    test(
      'menampilkan pertanyaan, streaming bertahap, lalu jawaban akhir',
      () async {
        final controller = StreamController<String>();
        repo.streamHandler = (_, _) => controller.stream;

        final pending = notifier().send('  Apa kabar?  ');
        await _flush();

        var current = state();
        expect(current.isStreaming, isTrue);
        expect(current.messages, hasLength(2));
        expect(current.messages[0].role, ChatRole.user);
        expect(current.messages[0].text, 'Apa kabar?');
        expect(current.messages[1].role, ChatRole.assistant);
        expect(current.messages[1].isStreaming, isTrue);
        expect(current.messages[1].text, isEmpty);

        controller.add('Halo ');
        await _flush();
        current = state();
        expect(current.messages[1].text, 'Halo ');
        expect(current.messages[1].isStreaming, isTrue);
        expect(current.isStreaming, isTrue);

        controller.add('kak!');
        await _flush();
        expect(state().messages[1].text, 'Halo kak!');

        await controller.close();
        await pending;

        current = state();
        expect(current.isStreaming, isFalse);
        expect(current.messages[1].text, 'Halo kak!');
        expect(current.messages[1].isStreaming, isFalse);
        expect(current.messages[1].isFallback, isFalse);
        expect(current.messages[1].pendingLabel, isNull);
        expect(repo.streamPrompts, ['Apa kabar?']);
        expect(repo.streamHistory.single, isEmpty);
      },
    );

    test('mengabaikan potongan kosong', () async {
      repo.streamHandler = (_, _) => Stream.fromIterable(['', 'Isi', '']);

      await notifier().send('Halo');

      expect(state().messages.last.text, 'Isi');
      expect(state().messages.last.isFallback, isFalse);
    });

    test(
      'menolak data pribadi lewat inputError tanpa memanggil repository',
      () async {
        await notifier().send('NIK saya 3507012345678901');

        final current = state();
        expect(current.messages, isEmpty);
        expect(current.isStreaming, isFalse);
        expect(current.inputError, PrivacyGuard.privacyMessage);
        expect(repo.streamPrompts, isEmpty);
      },
    );

    test('menolak pertanyaan kosong lewat inputError', () async {
      await notifier().send('   ');

      expect(state().messages, isEmpty);
      expect(state().inputError, contains('Tulis pertanyaan'));
      expect(repo.streamPrompts, isEmpty);
    });

    test('inputError hilang saat pertanyaan valid dikirim', () async {
      await notifier().send('NIK saya 3507012345678901');
      expect(state().inputError, isNotNull);

      await notifier().send('Tips belajar fokus');

      expect(state().inputError, isNull);
      expect(state().messages, hasLength(2));
    });

    test('setInputError dan clearInputError mengatur pesan kesalahan', () {
      notifier().setInputError('Ada masalah');
      expect(state().inputError, 'Ada masalah');

      notifier().clearInputError();
      expect(state().inputError, isNull);

      notifier().setInputError('Lagi');
      notifier().setInputError(null);
      expect(state().inputError, isNull);
    });

    test('mengabaikan send baru selama streaming berjalan', () async {
      final controller = StreamController<String>();
      repo.streamHandler = (_, _) => controller.stream;

      final first = notifier().send('Pertama');
      await _flush();
      await notifier().send('Kedua');

      expect(repo.streamPrompts, ['Pertama']);
      expect(
        state().messages.where((m) => m.role == ChatRole.user),
        hasLength(1),
      );

      controller.add('Selesai');
      await controller.close();
      await first;
    });
  });

  group('fallback dan retry', () {
    test(
      'error jaringan menampilkan panduan lokal berlabel fallback',
      () async {
        repo.streamError = const AiException(
          AiErrorKind.network,
          'Tidak dapat terhubung ke layanan AI. Periksa koneksi internet.',
        );

        await notifier().send('Tips belajar fokus');

        final current = state();
        expect(current.isStreaming, isFalse);
        final fallback = current.messages.last;
        expect(fallback.role, ChatRole.assistant);
        expect(fallback.isFallback, isTrue);
        expect(fallback.isStreaming, isFalse);
        expect(fallback.text, LocalFallback.answerFor('Tips belajar fokus'));
        expect(fallback.text, contains('Tips belajar fokus'));
        expect(fallback.errorMessage, contains('Tidak dapat terhubung'));
      },
    );

    test('retryLast mengganti bubble fallback dengan jawaban asli', () async {
      repo.streamError = const AiException(
        AiErrorKind.server,
        'Layanan AI sedang sibuk.',
      );
      await notifier().send('Tips fokus');
      expect(state().messages.last.isFallback, isTrue);
      final fallbackId = state().messages.last.id;

      repo.streamError = null;
      repo.answer = 'Jawaban asli dari AI';
      await notifier().retryLast();

      final current = state();
      expect(current.messages, hasLength(2));
      expect(current.messages.last.id, fallbackId);
      expect(current.messages.last.isFallback, isFalse);
      expect(current.messages.last.text, 'Jawaban asli dari AI');
      expect(current.messages.last.errorMessage, isNull);
      expect(repo.streamPrompts, ['Tips fokus', 'Tips fokus']);
      // Riwayat untuk retry tidak memuat pesan fallback.
      expect(repo.streamHistory.last, isEmpty);
    });

    test(
      'retryLast setelah beberapa percakapan hanya mengirim riwayat valid',
      () async {
        await notifier().send('Pertama');
        repo.answer = 'Kedua';
        await notifier().send('Kedua');
        repo.streamError = const AiException(AiErrorKind.network, 'Putus');
        await notifier().send('Ketiga');
        expect(state().messages.last.isFallback, isTrue);

        repo.streamError = null;
        repo.answer = 'Ketiga pulih';
        await notifier().retryLast();

        expect(repo.streamHistory.last.map((m) => m.text).toList(), [
          'Pertama',
          'Jawaban palsu',
          'Kedua',
          'Kedua',
        ]);
        expect(state().messages.where((m) => m.isFallback), isEmpty);
        expect(state().messages.last.text, 'Ketiga pulih');
      },
    );

    test(
      'retryLast tanpa pertanyaan sebelumnya tidak melakukan apa-apa',
      () async {
        await notifier().retryLast();

        expect(state().messages, isEmpty);
        expect(repo.streamPrompts, isEmpty);
      },
    );

    test(
      'stream selesai tanpa teks dianggap fallback jawaban kosong',
      () async {
        repo.streamHandler = (_, _) => Stream.fromIterable(['   ', '']);

        await notifier().send('Halo');

        final fallback = state().messages.last;
        expect(fallback.isFallback, isTrue);
        expect(fallback.text, LocalFallback.answerFor('Halo'));
        expect(fallback.errorMessage, contains('kosong'));
      },
    );

    test('error non-AiException dipetakan ke pesan umum', () async {
      repo.streamError = StateError('rahasia internal');

      await notifier().send('Halo');

      final fallback = state().messages.last;
      expect(fallback.isFallback, isTrue);
      expect(
        fallback.errorMessage,
        'Terjadi kendala saat menghubungi layanan AI.',
      );
      expect(fallback.errorMessage, isNot(contains('rahasia internal')));
    });

    test(
      'exception sinkron saat membuat stream juga menjadi fallback',
      () async {
        repo.streamHandler = (_, _) => throw StateError('gagal sinkron');

        await notifier().send('Halo');

        final current = state();
        expect(current.isStreaming, isFalse);
        expect(current.messages.last.isFallback, isTrue);
        expect(current.messages.last.text, LocalFallback.answerFor('Halo'));
      },
    );
  });

  group('riwayat percakapan', () {
    test('riwayat dibatasi 6 pesan valid terakhir', () async {
      repo.answer = 'Jawaban';

      for (var i = 0; i < 5; i++) {
        await notifier().send('Pertanyaan $i');
      }

      expect(repo.streamHistory[0], isEmpty);
      expect(repo.streamHistory[1], hasLength(2));
      expect(repo.streamHistory[3], hasLength(6));
      expect(repo.streamHistory[4].map((m) => m.text).toList(), [
        'Pertanyaan 1',
        'Jawaban',
        'Pertanyaan 2',
        'Jawaban',
        'Pertanyaan 3',
        'Jawaban',
      ]);
      expect(repo.streamHistory[4].map((m) => m.role).toList(), [
        ChatRole.user,
        ChatRole.assistant,
        ChatRole.user,
        ChatRole.assistant,
        ChatRole.user,
        ChatRole.assistant,
      ]);
    });

    test(
      'pesan fallback dan pemberitahuan media tidak masuk riwayat',
      () async {
        repo.streamError = const AiException(AiErrorKind.network, 'Putus');
        await notifier().send('Gagal dulu');

        repo.streamError = null;
        repo.answer = 'Pulih';
        notifier().addUserNotice('Rekaman suara (ai_voice.wav)');
        await notifier().send('Sekarang');

        expect(repo.streamHistory.last, isEmpty);
      },
    );
  });

  group('pesan media dan reset', () {
    test('alur media: pemberitahuan, tugas berjalan, lalu selesai', () async {
      notifier().addUserNotice('Ekstrak teks dari gambar catatan.png');

      final id = notifier().beginAssistantTask(
        'Membaca teks pada gambar...',
        badge: 'OCR',
      );

      var current = state();
      expect(current.isStreaming, isTrue);
      expect(current.messages.last.id, id);
      expect(current.messages.last.isStreaming, isTrue);
      expect(current.messages.last.pendingLabel, 'Membaca teks pada gambar...');
      expect(current.messages.last.badge, 'OCR');
      expect(current.messages.first.includeInHistory, isFalse);

      notifier().completeAssistantTask(id, 'Isi dokumen', badge: 'HASIL OCR');

      current = state();
      expect(current.isStreaming, isFalse);
      expect(current.messages.last.isStreaming, isFalse);
      expect(current.messages.last.pendingLabel, isNull);
      expect(current.messages.last.text, 'Isi dokumen');
      expect(current.messages.last.badge, 'HASIL OCR');
    });

    test('tugas media gagal ditandai badge GAGAL dan pesan error', () {
      final id = notifier().beginAssistantTask(
        'Mentranskripsi audio...',
        badge: 'STT',
      );

      notifier().failAssistantTask(id, 'Koneksi terputus');

      final message = state().messages.last;
      expect(message.isStreaming, isFalse);
      expect(message.text, isEmpty);
      expect(message.errorMessage, 'Koneksi terputus');
      expect(message.badge, 'GAGAL');
      expect(state().isStreaming, isFalse);
    });

    test('removeMessage menghapus pesan dan menurunkan status streaming', () {
      final id = notifier().beginAssistantTask(
        'Mentranskripsi audio...',
        badge: 'STT',
      );

      notifier().removeMessage(id);

      expect(state().messages, isEmpty);
      expect(state().isStreaming, isFalse);
    });

    test('addUserNotice diabaikan selama streaming', () async {
      final controller = StreamController<String>();
      repo.streamHandler = (_, _) => controller.stream;

      final pending = notifier().send('Halo');
      await _flush();
      notifier().addUserNotice('Tidak boleh masuk');

      expect(state().messages, hasLength(2));

      controller.add('Oke');
      await controller.close();
      await pending;
    });

    test('reset membatalkan stream, mengosongkan pesan, dan melupakan pertanyaan terakhir', () async {
      final controller = StreamController<String>();
      repo.streamHandler = (_, _) => controller.stream;

      final pending = notifier().send('Halo');
      await _flush();
      controller.add('Sebagian');
      await _flush();
      expect(state().messages.last.text, 'Sebagian');

      notifier().reset();
      await pending;

      expect(state().messages, isEmpty);
      expect(state().isStreaming, isFalse);
      expect(state().inputError, isNull);

      // Stream yang sudah dibatalkan tidak boleh mengubah state setelah reset.
      controller.add('Sisa');
      await controller.close();
      await _flush();
      expect(state().messages, isEmpty);

      await notifier().retryLast();
      expect(repo.streamPrompts, ['Halo']);
      expect(state().messages, isEmpty);
    });
  });

  group('ApiKeyStatusNotifier', () {
    test('memuat status awal dari use case hasApiKey', () async {
      repo.hasKey = true;
      final c = createContainer();
      addTearDown(c.dispose);

      final hasKey = await c.read(apiKeyStatusProvider.future);

      expect(hasKey, isTrue);
      expect(c.read(apiKeyStatusProvider).value, isTrue);
    });

    test('save menyimpan key ter-trim dan mengembalikan null', () async {
      final c = createContainer();
      addTearDown(c.dispose);
      await c.read(apiKeyStatusProvider.future);

      final error = await c
          .read(apiKeyStatusProvider.notifier)
          .save('  kunci-valid-1234567890  ');

      expect(error, isNull);
      expect(repo.savedKeys, ['kunci-valid-1234567890']);
      expect(c.read(apiKeyStatusProvider).value, isTrue);
    });

    test(
      'save mengembalikan pesan error untuk key kosong atau mengandung spasi',
      () async {
        final c = createContainer();
        addTearDown(c.dispose);
        await c.read(apiKeyStatusProvider.future);

        final emptyError = await c
            .read(apiKeyStatusProvider.notifier)
            .save('   ');
        final spacedError = await c
            .read(apiKeyStatusProvider.notifier)
            .save('kunci ada spasi');

        expect(emptyError, contains('tidak boleh kosong'));
        expect(spacedError, contains('tidak valid'));
        expect(repo.savedKeys, isEmpty);
        expect(c.read(apiKeyStatusProvider).value, isFalse);
      },
    );

    test('clear menghapus key dan memperbarui status', () async {
      repo.hasKey = true;
      final c = createContainer();
      addTearDown(c.dispose);
      await c.read(apiKeyStatusProvider.future);

      await c.read(apiKeyStatusProvider.notifier).clear();

      expect(repo.clearCalls, 1);
      expect(repo.hasKey, isFalse);
      expect(c.read(apiKeyStatusProvider).value, isFalse);
    });
  });
}
