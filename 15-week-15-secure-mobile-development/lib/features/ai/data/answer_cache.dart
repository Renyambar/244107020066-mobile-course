import 'dart:collection';

class _CacheEntry {
  const _CacheEntry(this.value, this.expiresAt);

  final String value;
  final DateTime expiresAt;
}

/// Cache jawaban di memori sesi (LRU + TTL) untuk menekan panggilan berulang
/// ke AI API. Tidak disimpan ke disk sehingga hilang saat aplikasi ditutup.
class AnswerCache {
  AnswerCache({
    this.maxEntries = 30,
    this.ttl = const Duration(minutes: 10),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final int maxEntries;
  final Duration ttl;
  final DateTime Function() _now;
  final LinkedHashMap<String, _CacheEntry> _entries = LinkedHashMap();

  int get length => _entries.length;

  String? get(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (!_now().isBefore(entry.expiresAt)) {
      _entries.remove(key);
      return null;
    }
    // Segarkan posisi LRU.
    _entries.remove(key);
    _entries[key] = entry;
    return entry.value;
  }

  void put(String key, String value) {
    _entries.remove(key);
    while (_entries.length >= maxEntries) {
      _entries.remove(_entries.keys.first);
    }
    _entries[key] = _CacheEntry(value, _now().add(ttl));
  }

  void clear() => _entries.clear();
}
