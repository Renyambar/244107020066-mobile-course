import 'package:flutter/material.dart';

/// Saran pertanyaan yang ramah untuk memulai percakapan.
class ChatSuggestion {
  const ChatSuggestion({
    required this.label,
    required this.prompt,
    required this.icon,
  });

  final String label;
  final String prompt;
  final IconData icon;
}

const chatSuggestions = [
  ChatSuggestion(
    label: 'Buat ringkasan materi',
    prompt: 'Buat ringkasan singkat materi kuliah minggu ini.',
    icon: Icons.summarize_outlined,
  ),
  ChatSuggestion(
    label: 'Ide judul catatan',
    prompt: 'Beri tiga ide judul catatan tentang belajar Flutter.',
    icon: Icons.lightbulb_outline_rounded,
  ),
  ChatSuggestion(
    label: 'Tips belajar fokus',
    prompt: 'Bagaimana tips belajar fokus saat menyusun catatan?',
    icon: Icons.school_outlined,
  ),
];

/// Empty state halaman chat: sapaan, saran pertanyaan, dan info biaya/privasi.
class ChatEmptyState extends StatelessWidget {
  const ChatEmptyState({super.key, required this.onSuggestion});

  final ValueChanged<ChatSuggestion> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.85),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 38,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Halo, aku Asisten Catatan',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tanyakan ide menulis, ringkasan materi, atau cara belajar efektif. '
            'Jawaban AI bisa keliru, jadi periksa lagi sebelum dipakai.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Coba tanya',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < chatSuggestions.length; i++)
                ActionChip(
                  key: Key('suggestion-$i'),
                  avatar: Icon(
                    chatSuggestions[i].icon,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  label: Text(
                    chatSuggestions[i].label,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.9,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onPressed: () => onSuggestion(chatSuggestions[i]),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Maks. 20 permintaan/hari. Riwayat chat hanya ada di '
                    'perangkat ini.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
