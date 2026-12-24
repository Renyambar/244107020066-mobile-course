import '../entities/note.dart';

/// Aturan bisnis pencarian judul catatan (use case murni).
///
/// * Query di-trim dan dibandingkan tanpa membedakan huruf besar/kecil.
/// * Query kosong atau hanya spasi berarti tidak ada filter.
/// * Hanya judul yang dicocokkan; urutan daftar dipertahankan.
class SearchNotes {
  const SearchNotes();

  List<Note> call(List<Note> notes, String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return List<Note>.unmodifiable(notes);

    return notes
        .where((note) => note.title.toLowerCase().contains(needle))
        .toList(growable: false);
  }

  /// Apakah query berisi kata kunci yang benar-benar aktif.
  bool hasActiveQuery(String query) => query.trim().isNotEmpty;
}
