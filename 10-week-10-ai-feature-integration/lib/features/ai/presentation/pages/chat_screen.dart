import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/ai_dependencies.dart';
import '../../domain/ai_exception.dart';
import '../../domain/privacy_guard.dart';
import '../providers/ai_providers.dart';
import '../widgets/api_key_dialog.dart';
import '../widgets/attachment_sheet.dart';
import '../widgets/chat_empty_state.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/chat_message_bubble.dart';
import '../widgets/media_consent_dialog.dart';
import '../widgets/voice_recorder_sheet.dart';

/// Halaman Asisten Catatan AI: chat streaming, OCR, deskripsi gambar, dan
/// Speech-to-Text. Semua akses jaringan/storage lewat provider (bukan widget).
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _hasKey => ref.read(apiKeyStatusProvider).value ?? false;

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _send() {
    if (ref.read(chatProvider).isStreaming) return;
    final text = _inputController.text;
    final notifier = ref.read(chatProvider.notifier);
    final validation = PrivacyGuard.validate(text);
    if (validation != null) {
      notifier.setInputError(validation);
      return;
    }
    _inputController.clear();
    FocusScope.of(context).unfocus();
    unawaited(notifier.send(text));
  }

  void _sendSuggestion(ChatSuggestion suggestion) {
    _inputController.text = suggestion.prompt;
    _send();
  }

  void _startNewChat() {
    FocusScope.of(context).unfocus();
    _inputController.clear();
    ref.read(chatProvider.notifier).reset();
  }

  Future<void> _openAttachmentSheet() async {
    await AttachmentSheet.show(
      context,
      onOcr: () {
        if (mounted) unawaited(_pickImageFor(ocr: true));
      },
      onDescribe: () {
        if (mounted) unawaited(_pickImageFor(ocr: false));
      },
      onVoice: () {
        if (mounted) unawaited(_startVoiceTranscription());
      },
    );
  }

  Future<void> _showNeedKeyDialog() async {
    final goToSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.key_off_rounded),
        title: const Text('API key belum diatur'),
        content: const Text(
          'Fitur OCR, deskripsi gambar, dan transkripsi suara membutuhkan '
          'API key Gemini. Simpan API key dulu lewat ikon kunci.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Atur API key'),
          ),
        ],
      ),
    );
    if (goToSettings == true && mounted) {
      await ApiKeyDialog.show(context);
    }
  }

  String _imageMime(String fileName, {String? fallbackMime}) {
    final mime = fallbackMime?.toLowerCase().trim();
    if (mime != null && mime.startsWith('image/')) {
      return mime;
    }
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _pickImageFor({required bool ocr}) async {
    if (!_hasKey) {
      await _showNeedKeyDialog();
      return;
    }
    if (ref.read(chatProvider).isStreaming) return;

    final source = await showDialog<ImageSource>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Pilih sumber gambar'),
        children: [
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(dialogContext).pop(ImageSource.gallery),
            child: const ListTile(
              leading: Icon(Icons.photo_library_outlined),
              title: Text('Galeri'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () =>
                Navigator.of(dialogContext).pop(ImageSource.camera),
            child: const ListTile(
              leading: Icon(Icons.photo_camera_outlined),
              title: Text('Kamera'),
            ),
          ),
        ],
      ),
    );
    if (source == null || !mounted) return;

    XFile? file;
    try {
      file = await ref
          .read(imagePickerProvider)
          .pickImage(source: source, maxWidth: 1600, imageQuality: 80);
    } catch (_) {
      _showSnack('Tidak dapat membuka gambar. Periksa izin kamera/galeri.');
      return;
    }
    if (file == null || !mounted) return;

    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      _showSnack('Gambar tidak dapat dibaca.');
      return;
    }
    if (!mounted) return;

    final approved = await showMediaConsentDialog(
      context,
      imageBytes: bytes,
      title: ocr ? 'Kirim gambar untuk OCR?' : 'Kirim gambar untuk deskripsi?',
      message:
          'Gambar akan dikirim ke Gemini API. Pastikan gambar tidak memuat NIK, '
          'nomor HP, alamat, atau data pribadi lain.',
    );
    if (!approved || !mounted) return;

    final mimeType = _imageMime(file.name, fallbackMime: file.mimeType);
    final fileName = file.name.trim().isNotEmpty ? file.name.trim() : 'gambar';
    final chat = ref.read(chatProvider.notifier);
    chat.addUserNotice(
      ocr
          ? 'Ekstrak teks dari gambar $fileName'
          : 'Deskripsikan gambar $fileName',
    );
    final placeholderId = chat.beginAssistantTask(
      ocr ? 'Membaca teks pada gambar...' : 'Mengamati gambar...',
      badge: ocr ? 'OCR' : 'DESKRIPSI',
    );

    try {
      final text = ocr
          ? await ref.read(recognizeTextProvider)(
              bytes: bytes,
              mimeType: mimeType,
            )
          : await ref.read(describeImageProvider)(
              bytes: bytes,
              mimeType: mimeType,
            );
      chat.completeAssistantTask(
        placeholderId,
        text,
        badge: ocr ? 'HASIL OCR' : 'DESKRIPSI GAMBAR',
      );
    } on AiException catch (error) {
      chat.failAssistantTask(placeholderId, error.message);
    } catch (_) {
      chat.failAssistantTask(
        placeholderId,
        'Gambar gagal diproses. Coba lagi nanti.',
      );
    }
  }

  Future<void> _startVoiceTranscription() async {
    if (!_hasKey) {
      await _showNeedKeyDialog();
      return;
    }
    if (ref.read(chatProvider).isStreaming) return;

    final audio = await VoiceRecorderSheet.show(context);
    if (audio == null || !mounted) return;

    final approved = await showMediaConsentDialog(
      context,
      title: 'Kirim rekaman untuk transkripsi?',
      message:
          'Rekaman suara akan dikirim ke Gemini API untuk diubah menjadi teks. '
          'Jangan rekam data pribadi seperti NIK, nomor HP, atau alamat.',
    );
    if (!approved || !mounted) return;

    final chat = ref.read(chatProvider.notifier);
    chat.addUserNotice('Rekaman suara (${audio.fileName})');
    final placeholderId = chat.beginAssistantTask(
      'Mentranskripsi audio...',
      badge: 'STT',
    );

    try {
      final text = await ref.read(transcribeAudioProvider)(
        bytes: audio.bytes,
        mimeType: audio.mimeType,
      );
      chat.removeMessage(placeholderId);
      if (!mounted) return;
      _inputController.text = text;
      _inputController.selection = TextSelection.collapsed(offset: text.length);
      _showSnack('Transkripsi siap di kolom input. Periksa lalu tekan Kirim.');
    } on AiException catch (error) {
      chat.failAssistantTask(placeholderId, error.message);
    } catch (_) {
      chat.failAssistantTask(
        placeholderId,
        'Rekaman gagal ditranskripsi. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(chatProvider);
    final hasKey = ref.watch(apiKeyStatusProvider).value ?? false;
    ref.listen<ChatState>(chatProvider, (_, _) => _scrollToBottom());

    return Scaffold(
      key: const Key('chat-screen'),
      appBar: AppBar(
        leading: IconButton(
          key: const Key('chat-back-button'),
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Asisten Catatan',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              hasKey
                  ? 'API key tersimpan di perangkat'
                  : 'Mode offline • API key belum diatur',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: hasKey
                    ? theme.colorScheme.primary
                    : const Color(0xFF9A6400),
                fontWeight: FontWeight.w600,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('api-key-button'),
            tooltip: 'Atur API key',
            onPressed: () => ApiKeyDialog.show(context),
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.key_rounded, size: 22),
                if (!hasKey)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE08A00),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            key: const Key('new-chat-button'),
            tooltip: 'Percakapan baru',
            onPressed: state.messages.isEmpty ? null : _startNewChat,
            icon: const Icon(Icons.delete_sweep_outlined, size: 22),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          const _PrivacyNoticeStrip(),
          Expanded(
            child: state.messages.isEmpty
                ? ChatEmptyState(onSuggestion: _sendSuggestion)
                : ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    children: [
                      for (final message in state.messages)
                        ChatMessageBubble(
                          key: ValueKey(message.id),
                          message: message,
                          onRetry: message.isFallback
                              ? () =>
                                    ref.read(chatProvider.notifier).retryLast()
                              : null,
                        ),
                    ],
                  ),
          ),
          ChatInputBar(
            controller: _inputController,
            isStreaming: state.isStreaming,
            inputError: state.inputError,
            onChanged: (_) => ref.read(chatProvider.notifier).clearInputError(),
            onSend: _send,
            onAttach: _openAttachmentSheet,
            onDismissError: () =>
                ref.read(chatProvider.notifier).clearInputError(),
          ),
        ],
      ),
    );
  }
}

class _PrivacyNoticeStrip extends StatelessWidget {
  const _PrivacyNoticeStrip();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0D7A8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.shield_outlined,
              size: 15,
              color: Color(0xFF8A5A00),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              'Jangan kirim NIK, nomor HP, alamat, atau data pribadi lain ke AI.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: const Color(0xFF6B4A00),
                fontSize: 11,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
