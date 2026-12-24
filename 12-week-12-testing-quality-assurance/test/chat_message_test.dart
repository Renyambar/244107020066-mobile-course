import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/entities/chat_message.dart';
import 'package:week12_testing_quality_assurance/features/ai/domain/local_fallback.dart';

void main() {
  final created = DateTime(2026, 12, 23, 9);

  ChatMessage base() => ChatMessage(
    id: 'm1',
    role: ChatRole.assistant,
    text: 'Halo',
    createdAt: created,
    pendingLabel: 'Memuat...',
    badge: 'OCR',
  );

  test('copyWith mengubah field yang diminta tanpa mengubah field lain', () {
    final updated = base().copyWith(
      text: 'Halo dunia',
      isStreaming: true,
      errorMessage: 'Gagal',
    );

    expect(updated.id, 'm1');
    expect(updated.role, ChatRole.assistant);
    expect(updated.createdAt, created);
    expect(updated.text, 'Halo dunia');
    expect(updated.isStreaming, isTrue);
    expect(updated.errorMessage, 'Gagal');
    expect(updated.pendingLabel, 'Memuat...');
    expect(updated.badge, 'OCR');
    expect(updated.includeInHistory, isTrue);
  });

  test('clearPending dan clearError menghapus nilai sebelumnya', () {
    final withError = base().copyWith(errorMessage: 'Gagal');
    final cleared = withError.copyWith(clearPending: true, clearError: true);

    expect(cleared.pendingLabel, isNull);
    expect(cleared.errorMessage, isNull);
    expect(cleared.isFallback, isFalse);
  });

  test('isFallback dapat diubah dan dipertahankan copyWith berikutnya', () {
    final fallback = base().copyWith(isFallback: true, clearPending: true);

    expect(fallback.isFallback, isTrue);
    expect(fallback.copyWith(text: 'Baru').isFallback, isTrue);
  });

  test('kesamaan nilai berdasarkan seluruh field', () {
    expect(base(), base());
    expect(base().hashCode, base().hashCode);
    expect(base() == base().copyWith(text: 'Beda'), isFalse);
    expect(base() == base().copyWith(isStreaming: true), isFalse);
    expect(base() == base().copyWith(badge: 'LAIN'), isFalse);
  });

  test(
    'LocalFallback menghasilkan panduan lokal dengan topik yang dipotong',
    () {
      final answer = LocalFallback.answerFor('  Tips   belajar fokus  ');

      expect(answer, contains('"Tips belajar fokus"'));
      expect(answer, contains('Layanan AI belum bisa dihubungi'));
      expect(answer, contains('1. '));
      expect(LocalFallback.offlineBadge, 'MODE OFFLINE');

      final longPrompt = 'a' * 100;
      final longAnswer = LocalFallback.answerFor(longPrompt);
      expect(longAnswer, contains('${'a' * 61}...'));
      expect(longAnswer, isNot(contains('a' * 62)));
    },
  );
}
