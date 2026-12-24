/// Peran pengirim pesan pada percakapan AI.
enum ChatRole { user, assistant }

/// Entitas pesan percakapan. Murni Dart: tidak tahu HTTP, storage, atau UI.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.isFallback = false,
    this.isStreaming = false,
    this.errorMessage,
    this.pendingLabel,
    this.badge,
    this.includeInHistory = true,
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime createdAt;

  /// `true` bila teks berasal dari panduan lokal, bukan dari model AI.
  final bool isFallback;

  /// `true` selama balasan masih dialirkan (streaming) atau media diproses.
  final bool isStreaming;

  /// Alasan kegagalan yang ramah pengguna (ditampilkan di bawah bubble).
  final String? errorMessage;

  /// Teks status saat bubble asisten belum memiliki konten (mis. OCR).
  final String? pendingLabel;

  /// Label kecil di header bubble, mis. `HASIL OCR` atau `DESKRIPSI GAMBAR`.
  final String? badge;

  /// `false` untuk pemberitahuan media agar tidak ikut dikirim sebagai konteks.
  final bool includeInHistory;

  ChatMessage copyWith({
    String? text,
    bool? isFallback,
    bool? isStreaming,
    String? errorMessage,
    bool clearError = false,
    String? pendingLabel,
    bool clearPending = false,
    String? badge,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      createdAt: createdAt,
      isFallback: isFallback ?? this.isFallback,
      isStreaming: isStreaming ?? this.isStreaming,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      pendingLabel: clearPending ? null : (pendingLabel ?? this.pendingLabel),
      badge: badge ?? this.badge,
      includeInHistory: includeInHistory,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ChatMessage &&
            other.id == id &&
            other.role == role &&
            other.text == text &&
            other.createdAt == createdAt &&
            other.isFallback == isFallback &&
            other.isStreaming == isStreaming &&
            other.errorMessage == errorMessage &&
            other.pendingLabel == pendingLabel &&
            other.badge == badge &&
            other.includeInHistory == includeInHistory;
  }

  @override
  int get hashCode => Object.hash(
    id,
    role,
    text,
    createdAt,
    isFallback,
    isStreaming,
    errorMessage,
    pendingLabel,
    badge,
    includeInHistory,
  );
}
