import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/app/ai_dependencies.dart';
import 'package:week12_testing_quality_assurance/app/dependencies.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/clear_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/describe_image.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/has_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/recognize_text.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/save_api_key.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/send_ai_message.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/transcribe_audio.dart';
import 'package:week12_testing_quality_assurance/features/notes/domain/entities/note.dart';
import 'package:week12_testing_quality_assurance/main.dart';

import 'support/ai_fakes.dart';
import 'support/fakes.dart';

void main() {
  testWidgets(
    'tombol Tanya AI membuka Asisten Catatan dan tombol kembali mengembalikan daftar catatan',
    (tester) async {
      final noteRepo = FakeNoteRepository([
        Note(
          id: 1,
          title: 'Catatan Minggu 10',
          body: 'Integrasi fitur AI',
          updatedAt: DateTime(2026, 12, 23),
        ),
      ]);
      final aiRepo = FakeAiRepository(hasKey: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            noteRepositoryProvider.overrideWithValue(noteRepo),
            hasApiKeyProvider.overrideWithValue(HasApiKey(aiRepo)),
            saveApiKeyProvider.overrideWithValue(SaveApiKey(aiRepo)),
            clearApiKeyProvider.overrideWithValue(ClearApiKey(aiRepo)),
            sendAiMessageProvider.overrideWithValue(SendAiMessage(aiRepo)),
            recognizeTextProvider.overrideWithValue(RecognizeText(aiRepo)),
            describeImageProvider.overrideWithValue(DescribeImage(aiRepo)),
            transcribeAudioProvider.overrideWithValue(TranscribeAudio(aiRepo)),
          ],
          child: const Week10AiNotesApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Catatan Saya'), findsOneWidget);
      expect(find.text('Offline-first · Minggu 12'), findsOneWidget);
      expect(find.text('Catatan Minggu 10'), findsOneWidget);
      expect(find.text('Tanya AI'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-ai-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('chat-screen')), findsOneWidget);
      expect(find.text('Asisten Catatan'), findsOneWidget);
      expect(find.text('Halo, aku Asisten Catatan'), findsOneWidget);

      await tester.tap(find.byKey(const Key('chat-back-button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('chat-screen')), findsNothing);
      expect(find.text('Catatan Saya'), findsOneWidget);
      expect(find.text('Catatan Minggu 10'), findsOneWidget);
    },
  );
}
