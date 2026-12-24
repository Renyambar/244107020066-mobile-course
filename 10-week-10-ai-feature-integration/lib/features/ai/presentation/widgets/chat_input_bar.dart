import 'package:flutter/material.dart';

import '../../domain/ai_limits.dart';

/// Area input bawah: tombol lampiran, kolom teks, dan tombol kirim.
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.isStreaming,
    required this.inputError,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
    required this.onDismissError,
  });

  final TextEditingController controller;
  final bool isStreaming;
  final String? inputError;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onDismissError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (inputError != null)
                Container(
                  key: const Key('chat-input-error'),
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer.withValues(
                      alpha: 0.65,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.gpp_maybe_outlined,
                          size: 17,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          inputError!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('dismiss-input-error'),
                        tooltip: 'Tutup peringatan',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 16,
                        visualDensity: VisualDensity.compact,
                        onPressed: onDismissError,
                        icon: Icon(
                          Icons.close_rounded,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton.filledTonal(
                    key: const Key('attach-button'),
                    tooltip: 'Lampirkan gambar atau suara',
                    onPressed: isStreaming ? null : onAttach,
                    icon: const Icon(Icons.attach_file_rounded, size: 20),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      key: const Key('chat-input'),
                      controller: controller,
                      enabled: !isStreaming,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: AiLimits.maxPromptCharacters,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: onChanged,
                      buildCounter: (
                        context, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) => null,
                      decoration: InputDecoration(
                        hintText: isStreaming
                            ? 'Tunggu jawaban selesai...'
                            : 'Tulis pertanyaan...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (isStreaming)
                    IconButton.filled(
                      key: const Key('send-button'),
                      tooltip: 'AI sedang menjawab',
                      onPressed: null,
                      icon: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    IconButton.filled(
                      key: const Key('send-button'),
                      tooltip: 'Kirim',
                      onPressed: onSend,
                      icon: const Icon(Icons.send_rounded, size: 19),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
