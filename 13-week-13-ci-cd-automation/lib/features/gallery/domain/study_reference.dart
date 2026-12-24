/// Entitas kartu referensi belajar untuk demonstrasi Pagination,
/// CachedNetworkImage (`memCacheWidth`/`memCacheHeight`), dan SWR Cache.
class StudyReference {
  const StudyReference({
    required this.id,
    required this.title,
    required this.summary,
    required this.category,
    required this.imageUrl,
  });

  factory StudyReference.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    return StudyReference(
      id: id,
      title: (json['title'] as String?) ?? 'Referensi #$id',
      summary:
          (json['body'] as String?) ??
          (json['summary'] as String?) ??
          'Ringkasan materi perkuliahan.',
      category: (json['category'] as String?) ?? 'Mobile Dev',
      imageUrl:
          (json['imageUrl'] as String?) ??
          'https://picsum.photos/seed/catatan-$id/300/200',
    );
  }

  final int id;
  final String title;
  final String summary;
  final String category;
  final String imageUrl;
}
