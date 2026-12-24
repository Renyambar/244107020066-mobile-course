import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/ai_exception.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/usecases/send_ai_message.dart';

import 'support/ai_fakes.dart';

void main() {
  late FakeAiRepository repo;
  late SendAiMessage sendAiMessage;

  setUp(() {
    repo = FakeAiRepository(answer: 'Halo dari AI');
    sendAiMessage = SendAiMessage(repo);
  });

  test(
    'meneruskan prompt yang sudah di-trim dan history ke repository',
    () async {
      final history = [userMessage('Halo')];

      final chunks = await sendAiMessage
          .call(prompt: '  Apa kabar?  ', history: history)
          .toList();

      expect(chunks, ['Halo dari AI']);
      expect(repo.streamPrompts.single, 'Apa kabar?');
      expect(repo.streamHistory.single.single.text, 'Halo');
    },
  );

  test('menolak pertanyaan kosong dengan AiException invalidInput', () {
    expect(
      () => sendAiMessage.call(prompt: '   '),
      throwsA(
        isA<AiException>().having(
          (e) => e.kind,
          'kind',
          AiErrorKind.invalidInput,
        ),
      ),
    );
    expect(repo.streamPrompts, isEmpty);
  });

  test('menolak data pribadi sebelum menyentuh repository', () {
    expect(
      () => sendAiMessage.call(prompt: 'NIK saya 3507012345678901'),
      throwsA(
        isA<AiException>().having((e) => e.kind, 'kind', AiErrorKind.privacy),
      ),
    );
    expect(repo.streamPrompts, isEmpty);
  });
}
