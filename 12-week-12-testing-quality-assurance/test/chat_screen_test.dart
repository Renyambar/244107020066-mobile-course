import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:week12_testing_quality_assurance/app/ai_dependencies.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/ai_exception.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/privacy_guard.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/clear_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/describe_image.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/has_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/recognize_text.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/save_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/send_ai_message.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/transcribe_audio.dart';
import 'package:week12_testing_quality_assurance/features/ai/presentation/pages/chat_screen.dart';

import 'support/ai_fakes.dart';

final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _FakeImagePicker extends ImagePicker {
  _FakeImagePicker({this.file});

  XFile? file;
  Object? error;
  int calls = 0;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    calls++;
    final failure = error;
    if (failure != null) throw failure;
    return file;
  }
}

void main() {
  late FakeAiRepository repo;
  late FakeVoiceRecorder voice;
  late _FakeImagePicker picker;

  setUp(() {
    repo = FakeAiRepository(hasKey: false, answer: 'Jawaban AI palsu');
    voice = FakeVoiceRecorder();
    picker = _FakeImagePicker(
      file: XFile.fromData(
        _tinyPng,
        name: 'catatan.png',
        path: 'catatan.png',
        mimeType: 'image/png',
      ),
    );
  });

  Future<void> pumpChat(WidgetTester tester) async {
    // Gunakan ukuran layar ponsel agar tata letak sama seperti target aplikasi.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hasApiKeyProvider.overrideWithValue(HasApiKey(repo)),
          saveApiKeyProvider.overrideWithValue(SaveApiKey(repo)),
          clearApiKeyProvider.overrideWithValue(ClearApiKey(repo)),
          sendAiMessageProvider.overrideWithValue(SendAiMessage(repo)),
          recognizeTextProvider.overrideWithValue(RecognizeText(repo)),
          describeImageProvider.overrideWithValue(DescribeImage(repo)),
          transcribeAudioProvider.overrideWithValue(TranscribeAudio(repo)),
          voiceRecorderProvider.overrideWithValue(voice),
          imagePickerProvider.overrideWithValue(picker),
        ],
        child: const MaterialApp(home: ChatScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> sendText(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('chat-input')), text);
    await tester.tap(find.byKey(const Key('send-button')));
  }

  Future<void> openAttachmentOption(WidgetTester tester, Key option) async {
    await tester.tap(find.byKey(const Key('attach-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(option));
    await tester.pumpAndSettle();
  }

  group('tampilan awal', () {
    testWidgets('menampilkan empty state, saran, dan status mode offline', (
      tester,
    ) async {
      await pumpChat(tester);

      expect(find.byKey(const Key('chat-screen')), findsOneWidget);
      expect(find.text('Asisten Catatan'), findsOneWidget);
      expect(find.text('Mode offline • API key belum diatur'), findsOneWidget);
      expect(find.text('Halo, aku Asisten Catatan'), findsOneWidget);
      expect(find.text('Buat ringkasan materi'), findsOneWidget);
      expect(find.text('Ide judul catatan'), findsOneWidget);
      expect(find.text('Tips belajar fokus'), findsOneWidget);
      expect(find.textContaining('Jangan kirim NIK'), findsOneWidget);
      expect(find.textContaining('Maks. 20 permintaan/hari'), findsOneWidget);
      expect(find.byKey(const Key('retry-last-button')), findsNothing);
    });

    testWidgets('tombol percakapan baru nonaktif saat belum ada pesan', (
      tester,
    ) async {
      await pumpChat(tester);

      final button = tester.widget<IconButton>(
        find.byKey(const Key('new-chat-button')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets(
      'menampilkan status key tersimpan dan tombol percakapan baru aktif setelah ada pesan',
      (tester) async {
        repo.hasKey = true;
        await pumpChat(tester);

        expect(find.text('API key tersimpan di perangkat'), findsOneWidget);

        await sendText(tester, 'Halo');
        await tester.pumpAndSettle();

        final button = tester.widget<IconButton>(
          find.byKey(const Key('new-chat-button')),
        );
        expect(button.onPressed, isNotNull);
      },
    );
  });

  group('percakapan teks', () {
    testWidgets('menekan saran pertanyaan langsung mengirim ke AI', (
      tester,
    ) async {
      repo.hasKey = true;
      await pumpChat(tester);

      await tester.tap(find.byKey(const Key('suggestion-1')));
      await tester.pumpAndSettle();

      expect(repo.streamPrompts, [
        'Beri tiga ide judul catatan tentang belajar Flutter.',
      ]);
      expect(
        find.text('Beri tiga ide judul catatan tentang belajar Flutter.'),
        findsOneWidget,
      );
      expect(find.text('Jawaban AI palsu'), findsOneWidget);
      expect(find.text('Halo, aku Asisten Catatan'), findsNothing);
    });

    testWidgets(
      'jawaban gagal menampilkan bubble MODE OFFLINE dan tombol coba lagi',
      (tester) async {
        repo.streamError = const AiException(
          AiErrorKind.missingKey,
          'API key belum diatur. Buka ikon kunci di kanan atas.',
        );
        await pumpChat(tester);

        await sendText(tester, 'Tips belajar fokus');
        await tester.pumpAndSettle();

        expect(find.text('Tips belajar fokus'), findsOneWidget);
        expect(find.text('MODE OFFLINE'), findsOneWidget);
        expect(
          find.textContaining('Layanan AI belum bisa dihubungi'),
          findsOneWidget,
        );
        expect(find.textContaining('Buka ikon kunci'), findsOneWidget);
        expect(find.byKey(const Key('retry-last-button')), findsOneWidget);

        final input = tester.widget<TextField>(
          find.byKey(const Key('chat-input')),
        );
        expect(input.controller!.text, isEmpty);
      },
    );

    testWidgets(
      'tombol coba lagi mengirim ulang pertanyaan dan menampilkan jawaban',
      (tester) async {
        repo.streamError = const AiException(
          AiErrorKind.network,
          'Tidak dapat terhubung ke layanan AI. Periksa koneksi internet.',
        );
        await pumpChat(tester);
        await sendText(tester, 'Tips belajar fokus');
        await tester.pumpAndSettle();
        expect(find.text('MODE OFFLINE'), findsOneWidget);

        repo.streamError = null;
        await tester.tap(find.byKey(const Key('retry-last-button')));
        await tester.pumpAndSettle();

        expect(find.text('MODE OFFLINE'), findsNothing);
        expect(find.text('Jawaban AI palsu'), findsOneWidget);
        expect(repo.streamPrompts, [
          'Tips belajar fokus',
          'Tips belajar fokus',
        ]);
      },
    );

    testWidgets('pertanyaan dengan NIK ditolak di kolom input tanpa dikirim', (
      tester,
    ) async {
      repo.hasKey = true;
      await pumpChat(tester);

      await sendText(tester, 'NIK saya 3507012345678901');
      await tester.pump();

      expect(find.byKey(const Key('chat-input-error')), findsOneWidget);
      expect(find.text(PrivacyGuard.privacyMessage), findsOneWidget);
      expect(find.text('Halo, aku Asisten Catatan'), findsOneWidget);
      expect(repo.streamPrompts, isEmpty);

      final input = tester.widget<TextField>(
        find.byKey(const Key('chat-input')),
      );
      expect(input.controller!.text, 'NIK saya 3507012345678901');

      await tester.tap(find.byKey(const Key('dismiss-input-error')));
      await tester.pump();
      expect(find.byKey(const Key('chat-input-error')), findsNothing);

      // Kesalahan juga hilang otomatis saat pengguna mengubah isi input.
      await sendText(tester, 'NIK 3507012345678901');
      await tester.pump();
      expect(find.byKey(const Key('chat-input-error')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('chat-input')), 'Tips fokus');
      await tester.pump();
      expect(find.byKey(const Key('chat-input-error')), findsNothing);
    });

    testWidgets('pertanyaan kosong menampilkan kesalahan tanpa bubble', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.tap(find.byKey(const Key('send-button')));
      await tester.pump();

      expect(find.byKey(const Key('chat-input-error')), findsOneWidget);
      expect(
        find.textContaining('Tulis pertanyaan terlebih dahulu'),
        findsOneWidget,
      );
      expect(repo.streamPrompts, isEmpty);
    });

    testWidgets(
      'streaming menampilkan indikator loading lalu jawaban lengkap',
      (tester) async {
        repo.hasKey = true;
        final controller = StreamController<String>();
        repo.streamHandler = (_, _) => controller.stream;
        await pumpChat(tester);

        await sendText(tester, 'Jelaskan Riverpod');
        await tester.pump();
        await tester.pump();

        expect(find.text('AI sedang menulis...'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsWidgets);
        final inputWhileStreaming = tester.widget<TextField>(
          find.byKey(const Key('chat-input')),
        );
        expect(inputWhileStreaming.enabled, isFalse);
        final sendWhileStreaming = tester.widget<IconButton>(
          find.byKey(const Key('send-button')),
        );
        expect(sendWhileStreaming.onPressed, isNull);

        controller.add('Riverpod adalah ');
        await tester.pump();
        expect(find.textContaining('Riverpod adalah '), findsOneWidget);
        expect(find.text('Masih menulis...'), findsOneWidget);
        expect(find.text('AI sedang menulis...'), findsNothing);

        controller.add('pengelola state.');
        await tester.pump();
        expect(find.textContaining('pengelola state.'), findsOneWidget);

        await controller.close();
        await tester.pumpAndSettle();

        expect(find.text('Riverpod adalah pengelola state.'), findsOneWidget);
        expect(find.text('Masih menulis...'), findsNothing);
        final inputAfter = tester.widget<TextField>(
          find.byKey(const Key('chat-input')),
        );
        expect(inputAfter.enabled, isTrue);
      },
    );

    testWidgets('tombol percakapan baru mengosongkan percakapan dan input', (
      tester,
    ) async {
      repo.hasKey = true;
      await pumpChat(tester);
      await sendText(tester, 'Halo');
      await tester.pumpAndSettle();
      expect(find.text('Jawaban AI palsu'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('chat-input')), 'Draf baru');
      await tester.tap(find.byKey(const Key('new-chat-button')));
      await tester.pumpAndSettle();

      expect(find.text('Halo, aku Asisten Catatan'), findsOneWidget);
      expect(find.text('Jawaban AI palsu'), findsNothing);
      final input = tester.widget<TextField>(
        find.byKey(const Key('chat-input')),
      );
      expect(input.controller!.text, isEmpty);
    });
  });

  group('dialog API key', () {
    testWidgets('menyimpan key, menampilkan status, lalu menghapusnya', (
      tester,
    ) async {
      await pumpChat(tester);

      await tester.tap(find.byKey(const Key('api-key-button')));
      await tester.pumpAndSettle();
      expect(find.text('API Key Gemini'), findsOneWidget);

      // Validasi key kosong.
      await tester.tap(find.byKey(const Key('save-api-key-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('api-key-error')), findsOneWidget);
      expect(find.text('API key tidak boleh kosong.'), findsOneWidget);
      expect(repo.savedKeys, isEmpty);

      // Key terlalu pendek / ada spasi.
      await tester.enterText(find.byKey(const Key('api-key-field')), 'pendek');
      await tester.tap(find.byKey(const Key('save-api-key-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('tidak valid'), findsOneWidget);

      // Key valid tersimpan.
      await tester.enterText(
        find.byKey(const Key('api-key-field')),
        '  kunci-demo-1234567890  ',
      );
      await tester.tap(find.byKey(const Key('save-api-key-button')));
      await tester.pumpAndSettle();

      expect(find.text('API Key Gemini'), findsNothing);
      expect(repo.savedKeys, ['kunci-demo-1234567890']);
      expect(
        find.text('API key tersimpan di secure storage perangkat.'),
        findsOneWidget,
      );
      expect(find.text('API key tersimpan di perangkat'), findsOneWidget);

      // Tunggu snackbar pertama hilang agar snackbar berikutnya bisa tampil.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Buka lagi: status tersimpan tampil dan key tidak ditampilkan ulang.
      await tester.tap(find.byKey(const Key('api-key-button')));
      await tester.pumpAndSettle();
      expect(
        find.text('API key sudah tersimpan di perangkat ini.'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const Key('api-key-field')),
      );
      expect(field.controller!.text, isEmpty);
      expect(field.obscureText, isTrue);

      await tester.tap(find.byKey(const Key('toggle-api-key-visibility')));
      await tester.pump();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('api-key-field')))
            .obscureText,
        isFalse,
      );

      await tester.tap(find.byKey(const Key('delete-api-key-button')));
      await tester.pumpAndSettle();

      expect(repo.clearCalls, 1);
      expect(find.text('API key dihapus dari perangkat.'), findsOneWidget);
      expect(find.text('Mode offline • API key belum diatur'), findsOneWidget);
    });

    testWidgets('tombol batal menutup dialog tanpa menyimpan', (tester) async {
      await pumpChat(tester);

      await tester.tap(find.byKey(const Key('api-key-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('api-key-field')),
        'kunci-demo-1234567890',
      );
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.text('API Key Gemini'), findsNothing);
      expect(repo.savedKeys, isEmpty);
    });
  });

  group('lampiran media', () {
    testWidgets('bottom sheet menampilkan tiga pilihan media', (tester) async {
      await pumpChat(tester);

      await tester.tap(find.byKey(const Key('attach-button')));
      await tester.pumpAndSettle();

      expect(find.text('Lampirkan ke AI'), findsOneWidget);
      expect(find.text('Ekstrak teks (OCR)'), findsOneWidget);
      expect(find.text('Deskripsikan gambar'), findsOneWidget);
      expect(find.text('Rekam suara (Speech-to-Text)'), findsOneWidget);
      expect(find.byKey(const Key('option-ocr')), findsOneWidget);
      expect(find.byKey(const Key('option-describe')), findsOneWidget);
      expect(find.byKey(const Key('option-voice')), findsOneWidget);
    });

    testWidgets('memilih media tanpa API key menampilkan dialog pengingat', (
      tester,
    ) async {
      await pumpChat(tester);

      await openAttachmentOption(tester, const Key('option-ocr'));

      expect(find.text('API key belum diatur'), findsOneWidget);
      expect(picker.calls, 0);

      await tester.tap(find.text('Atur API key'));
      await tester.pumpAndSettle();
      expect(find.text('API Key Gemini'), findsOneWidget);
    });

    testWidgets('OCR: pilih galeri, setujui pratinjau, lalu teks tampil', (
      tester,
    ) async {
      repo.hasKey = true;
      await pumpChat(tester);

      await openAttachmentOption(tester, const Key('option-ocr'));
      expect(find.text('Pilih sumber gambar'), findsOneWidget);
      await tester.tap(find.text('Galeri'));
      await tester.pumpAndSettle();

      expect(find.text('Kirim gambar untuk OCR?'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();

      expect(picker.calls, 1);
      expect(repo.extractMimes, ['image/png']);
      expect(find.text('Ekstrak teks dari gambar catatan.png'), findsOneWidget);
      expect(find.text('HASIL OCR'), findsOneWidget);
      expect(find.text('Teks hasil OCR'), findsOneWidget);
    });

    testWidgets('OCR dibatalkan saat pengguna menolak persetujuan', (
      tester,
    ) async {
      repo.hasKey = true;
      await pumpChat(tester);

      await openAttachmentOption(tester, const Key('option-ocr'));
      await tester.tap(find.text('Kamera'));
      await tester.pumpAndSettle();
      expect(find.text('Kirim gambar untuk OCR?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(repo.extractMimes, isEmpty);
      expect(find.text('Halo, aku Asisten Catatan'), findsOneWidget);
    });

    testWidgets('deskripsi gambar menampilkan badge dan hasilnya', (
      tester,
    ) async {
      repo.hasKey = true;
      repo.describeResult = 'Gambar berisi papan tulis dan spidol.';
      await pumpChat(tester);

      await openAttachmentOption(tester, const Key('option-describe'));
      await tester.tap(find.text('Galeri'));
      await tester.pumpAndSettle();
      expect(find.text('Kirim gambar untuk deskripsi?'), findsOneWidget);
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();

      expect(repo.describeMimes, ['image/png']);
      expect(find.text('DESKRIPSI GAMBAR'), findsOneWidget);
      expect(
        find.text('Gambar berisi papan tulis dan spidol.'),
        findsOneWidget,
      );
    });

    testWidgets('kegagalan media ditandai badge GAGAL dengan pesan ramah', (
      tester,
    ) async {
      repo.hasKey = true;
      repo.mediaError = const AiException(
        AiErrorKind.network,
        'Tidak dapat terhubung ke layanan AI. Periksa koneksi internet.',
      );
      await pumpChat(tester);

      await openAttachmentOption(tester, const Key('option-ocr'));
      await tester.tap(find.text('Galeri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kirim'));
      await tester.pumpAndSettle();

      expect(find.text('GAGAL'), findsOneWidget);
      expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
    });

    testWidgets(
      'rekam suara: mulai, timer berjalan, berhenti, setujui, transkrip masuk input',
      (tester) async {
        repo.hasKey = true;
        repo.transcribeResult = 'Catat tugas minggu depan.';
        await pumpChat(tester);

        await openAttachmentOption(tester, const Key('option-voice'));
        expect(find.text('Rekam suara'), findsOneWidget);
        expect(find.text('Siap merekam'), findsOneWidget);
        expect(find.byKey(const Key('voice-stop-button')), findsNothing);

        await tester.tap(find.byKey(const Key('voice-record-button')));
        await tester.pump();
        await tester.pump();
        expect(find.text('Merekam 00:00 / 00:30'), findsOneWidget);
        expect(find.byKey(const Key('voice-stop-button')), findsOneWidget);

        await tester.pump(const Duration(seconds: 2));
        expect(find.text('Merekam 00:02 / 00:30'), findsOneWidget);

        await tester.tap(find.byKey(const Key('voice-stop-button')));
        await tester.pumpAndSettle();

        expect(voice.startCalls, 1);
        expect(voice.stopCalls, 1);
        expect(find.text('Kirim rekaman untuk transkripsi?'), findsOneWidget);
        await tester.tap(find.text('Kirim'));
        await tester.pumpAndSettle();

        expect(repo.transcribeMimes, ['audio/wav']);
        expect(find.text('Rekaman suara (ai_voice.wav)'), findsOneWidget);
        expect(
          find.text(
            'Transkripsi siap di kolom input. Periksa lalu tekan Kirim.',
          ),
          findsOneWidget,
        );
        final input = tester.widget<TextField>(
          find.byKey(const Key('chat-input')),
        );
        expect(input.controller!.text, 'Catat tugas minggu depan.');
      },
    );

    testWidgets(
      'dialog rekam suara menampilkan error bila mikrofon gagal dimulai',
      (tester) async {
        repo.hasKey = true;
        voice.startError = StateError('izin ditolak');
        await pumpChat(tester);

        await openAttachmentOption(tester, const Key('option-voice'));
        await tester.tap(find.byKey(const Key('voice-record-button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Tidak dapat memulai rekaman. Periksa izin mikrofon perangkat.',
          ),
          findsOneWidget,
        );
        expect(find.text('Siap merekam'), findsNothing);
      },
    );

    testWidgets(
      'tombol batal pada dialog rekam suara menutup tanpa transkripsi',
      (tester) async {
        repo.hasKey = true;
        await pumpChat(tester);

        await openAttachmentOption(tester, const Key('option-voice'));
        await tester.tap(find.byKey(const Key('voice-cancel-button')));
        await tester.pumpAndSettle();

        expect(find.text('Rekam suara'), findsNothing);
        expect(repo.transcribeMimes, isEmpty);
      },
    );
  });
}
