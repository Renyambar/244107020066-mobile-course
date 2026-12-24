import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/ai_dependencies.dart';
import '../../domain/ai_exception.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/local_fallback.dart';
import '../../domain/privacy_guard.dart';

// ---------------------------------------------------------------------------
// Status API key
// ---------------------------------------------------------------------------

class ApiKeyStatusNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(hasApiKeyProvider)();

  /// Menyimpan kunci; mengembalikan pesan kesalahan atau `null` bila sukses.
  Future<String?> save(String rawKey) async {
    try {
      await ref.read(saveApiKeyProvider)(rawKey);
      state = const AsyncData(true);
      return null;
    } on AiException catch (error) {
      return error.message;
    }
  }

  Future<void> clear() async {
    await ref.read(clearApiKeyProvider)();
    state = const AsyncData(false);
  }
}

final apiKeyStatusProvider = AsyncNotifierProvider<ApiKeyStatusNotifier, bool>(
  ApiKeyStatusNotifier.new,
  retry: (retryCount, error) => null,
);

// ---------------------------------------------------------------------------
// State percakapan
// ---------------------------------------------------------------------------

class ChatState {
  const ChatState({
    this.messages = const [],
    this.isStreaming = false,
    this.inputError,
  });

  final List<ChatMessage> messages;
  final bool isStreaming;
  final String? inputError;

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isStreaming,
    String? inputError,
    bool clearInputError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isStreaming: isStreaming ?? this.isStreaming,
      inputError: clearInputError ? null : (inputError ?? this.inputError),
    );
  }
}

class ChatNotifier extends Notifier<ChatState> {
  StreamSubscription<String>? _subscription;
  Completer<void>? _pendingRun;
  String? _lastPrompt;
  int _counter = 0;

  @override
  ChatState build() {
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });
    return const ChatState();
  }

  String _newId(String prefix) {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return '$prefix-$stamp-${_counter++}';
  }

  void setInputError(String? message) {
    if (message == null) {
      clearInputError();
    } else {
      state = state.copyWith(inputError: message);
    }
  }

  void clearInputError() {
    if (state.inputError != null) {
      state = state.copyWith(clearInputError: true);
    }
  }

  List<ChatMessage> _historyWindow(List<ChatMessage> messages) {
    final valid = <ChatMessage>[];
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      final isInvalid =
          !m.includeInHistory ||
          m.isFallback ||
          m.isStreaming ||
          m.pendingLabel != null ||
          m.errorMessage != null ||
          m.badge != null;
      if (isInvalid) continue;
      if (m.role == ChatRole.user && i + 1 < messages.length) {
        final next = messages[i + 1];
        if (next.role == ChatRole.assistant &&
            (next.isFallback ||
                next.errorMessage != null ||
                next.isStreaming ||
                next.pendingLabel != null)) {
          continue;
        }
      }
      valid.add(m);
    }
    if (valid.length <= 6) return valid;
    return valid.sublist(valid.length - 6);
  }

  Future<void> send(String raw) async {
    if (state.isStreaming) return;
    final validation = PrivacyGuard.validate(raw);
    if (validation != null) {
      state = state.copyWith(inputError: validation);
      return;
    }
    final prompt = raw.trim();
    final history = _historyWindow(state.messages);
    final userMessage = ChatMessage(
      id: _newId('u'),
      role: ChatRole.user,
      text: prompt,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isStreaming: true,
      clearInputError: true,
    );
    _lastPrompt = prompt;
    await _startStreaming(prompt: prompt, history: history);
  }

  /// Mengulang pertanyaan terakhir setelah jawaban fallback/error.
  Future<void> retryLast() async {
    if (state.isStreaming) return;
    final prompt = _lastPrompt;
    if (prompt == null) return;

    final messages = [...state.messages];
    String? existingAssistantId;
    if (messages.isNotEmpty && messages.last.role == ChatRole.assistant) {
      existingAssistantId = messages.removeLast().id;
    }
    final historySource =
        messages.isNotEmpty && messages.last.role == ChatRole.user
        ? messages.sublist(0, messages.length - 1)
        : messages;
    state = state.copyWith(
      messages: messages,
      isStreaming: true,
      clearInputError: true,
    );
    await _startStreaming(
      prompt: prompt,
      history: _historyWindow(historySource),
      existingAssistantId: existingAssistantId,
    );
  }

  Future<void> _startStreaming({
    required String prompt,
    required List<ChatMessage> history,
    String? existingAssistantId,
  }) async {
    final placeholderId = existingAssistantId ?? _newId('a');
    final placeholder = ChatMessage(
      id: placeholderId,
      role: ChatRole.assistant,
      text: '',
      createdAt: DateTime.now(),
      isStreaming: true,
    );
    state = state.copyWith(
      messages: [...state.messages, placeholder],
      isStreaming: true,
      clearInputError: true,
    );

    final buffer = StringBuffer();
    var receivedAny = false;
    final completer = Completer<void>();
    _pendingRun = completer;

    void finishRun() {
      if (!completer.isCompleted) completer.complete();
      if (identical(_pendingRun, completer)) _pendingRun = null;
    }

    Stream<String> stream;
    try {
      stream = ref.read(sendAiMessageProvider)(
        prompt: prompt,
        history: history,
      );
    } catch (error) {
      _applyFallback(placeholderId, prompt, error);
      state = state.copyWith(isStreaming: false);
      finishRun();
      await completer.future;
      return;
    }

    _subscription = stream.listen(
      (chunk) {
        if (chunk.isEmpty) return;
        receivedAny = true;
        buffer.write(chunk);
        _replaceMessage(
          placeholderId,
          (m) => m.copyWith(text: buffer.toString(), isStreaming: true),
        );
      },
      onError: (Object error, StackTrace _) {
        _applyFallback(placeholderId, prompt, error);
        state = state.copyWith(isStreaming: false);
        finishRun();
      },
      onDone: () {
        final text = buffer.toString().trim();
        if (!receivedAny || text.isEmpty) {
          _applyFallback(
            placeholderId,
            prompt,
            const AiException(
              AiErrorKind.emptyResponse,
              'AI mengembalikan jawaban kosong. Coba lagi.',
            ),
          );
        } else {
          _replaceMessage(
            placeholderId,
            (m) =>
                m.copyWith(text: text, isStreaming: false, clearPending: true),
          );
        }
        state = state.copyWith(isStreaming: false);
        finishRun();
      },
      cancelOnError: true,
    );
    await completer.future;
  }

  void _applyFallback(String id, String prompt, Object error) {
    final aiError = error is AiException
        ? error
        : const AiException(
            AiErrorKind.unknown,
            'Terjadi kendala saat menghubungi layanan AI.',
          );
    _replaceMessage(
      id,
      (m) => m.copyWith(
        text: LocalFallback.answerFor(prompt),
        isStreaming: false,
        isFallback: true,
        errorMessage: aiError.message,
        clearPending: true,
      ),
    );
  }

  void _replaceMessage(String id, ChatMessage Function(ChatMessage) update) {
    state = state.copyWith(
      messages: [
        for (final message in state.messages)
          if (message.id == id) update(message) else message,
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Pesan media (OCR, deskripsi gambar, transkripsi suara)
  // -------------------------------------------------------------------------

  void addUserNotice(String text) {
    if (state.isStreaming) return;
    final message = ChatMessage(
      id: _newId('u'),
      role: ChatRole.user,
      text: text,
      createdAt: DateTime.now(),
      includeInHistory: false,
    );
    state = state.copyWith(
      messages: [...state.messages, message],
      clearInputError: true,
    );
  }

  String beginAssistantTask(String label, {required String badge}) {
    final id = _newId('a');
    final message = ChatMessage(
      id: id,
      role: ChatRole.assistant,
      text: '',
      createdAt: DateTime.now(),
      isStreaming: true,
      pendingLabel: label,
      badge: badge,
    );
    state = state.copyWith(
      messages: [...state.messages, message],
      isStreaming: true,
    );
    return id;
  }

  void completeAssistantTask(String id, String text, {String? badge}) {
    _replaceMessage(
      id,
      (m) => m.copyWith(
        text: text,
        isStreaming: false,
        clearPending: true,
        badge: badge ?? m.badge,
      ),
    );
    state = state.copyWith(isStreaming: false);
  }

  void failAssistantTask(String id, String message) {
    _replaceMessage(
      id,
      (m) => m.copyWith(
        text: '',
        isStreaming: false,
        clearPending: true,
        errorMessage: message,
        badge: 'GAGAL',
      ),
    );
    state = state.copyWith(isStreaming: false);
  }

  void removeMessage(String id) {
    state = state.copyWith(
      messages: state.messages.where((m) => m.id != id).toList(),
      isStreaming: false,
    );
  }

  /// Menghapus percakapan dari memori dan membatalkan stream yang berjalan.
  void reset() {
    _subscription?.cancel();
    _subscription = null;
    final pending = _pendingRun;
    _pendingRun = null;
    if (pending != null && !pending.isCompleted) pending.complete();
    _lastPrompt = null;
    state = const ChatState();
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);
