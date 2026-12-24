import 'package:flutter_test/flutter_test.dart';
import 'package:week12_testing_quality_assurance/features/ai/data/answer_cache.dart';

void main() {
  test('menyimpan dan membaca kembali nilai', () {
    final cache = AnswerCache(now: () => DateTime(2026, 12, 23, 10));

    cache.put('halo', 'Halo juga');

    expect(cache.get('halo'), 'Halo juga');
    expect(cache.get('tidak-ada'), isNull);
    expect(cache.length, 1);
  });

  test('entri kedaluwarsa setelah TTL dan dihapus saat diakses', () {
    var clock = DateTime(2026, 12, 23, 10);
    final cache = AnswerCache(
      ttl: const Duration(minutes: 10),
      now: () => clock,
    );
    cache.put('a', '1');

    clock = DateTime(2026, 12, 23, 10, 9, 59);
    expect(cache.get('a'), '1');

    clock = DateTime(2026, 12, 23, 10, 10);
    expect(cache.get('a'), isNull);
    expect(cache.length, 0);
  });

  test(
    'menghapus entri paling lama yang jarang dipakai saat kapasitas penuh',
    () {
      final cache = AnswerCache(
        maxEntries: 3,
        now: () => DateTime(2026, 12, 23, 10),
      );
      cache.put('a', '1');
      cache.put('b', '2');
      cache.put('c', '3');

      // 'a' diakses ulang sehingga posisinya menjadi paling baru.
      expect(cache.get('a'), '1');
      cache.put('d', '4');

      expect(cache.get('b'), isNull);
      expect(cache.get('a'), '1');
      expect(cache.get('c'), '3');
      expect(cache.get('d'), '4');
      expect(cache.length, 3);
    },
  );

  test('menimpa nilai lama tanpa menambah jumlah entri', () {
    final cache = AnswerCache(now: () => DateTime(2026, 12, 23, 10));

    cache.put('a', 'lama');
    cache.put('a', 'baru');

    expect(cache.get('a'), 'baru');
    expect(cache.length, 1);
  });

  test('clear mengosongkan seluruh cache', () {
    final cache = AnswerCache(now: () => DateTime(2026, 12, 23, 10));
    cache.put('a', '1');
    cache.put('b', '2');

    cache.clear();

    expect(cache.length, 0);
    expect(cache.get('a'), isNull);
  });
}
