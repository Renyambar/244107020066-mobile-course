/// Entitas catatan — murni Dart dan tidak tahu apa-apa tentang SQLite,
/// Flutter, maupun HTTP.
class Note {
  const Note({
    this.id,
    required this.title,
    this.body = '',
    required this.updatedAt,
  });

  final int? id;
  final String title;
  final String body;
  final DateTime updatedAt;

  Note copyWith({int? id, String? title, String? body, DateTime? updatedAt}) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Note &&
            other.id == id &&
            other.title == title &&
            other.body == body &&
            other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(id, title, body, updatedAt);

  @override
  String toString() => 'Note(id: $id, title: $title)';
}
