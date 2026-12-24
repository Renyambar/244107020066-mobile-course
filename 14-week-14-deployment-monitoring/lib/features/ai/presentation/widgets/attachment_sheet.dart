import 'package:flutter/material.dart';

/// Bottom sheet pilihan media: OCR, deskripsi gambar, dan rekam suara.
class AttachmentSheet extends StatelessWidget {
  const AttachmentSheet({
    super.key,
    required this.onSelectOcr,
    required this.onSelectDescribe,
    required this.onSelectVoice,
  });

  final VoidCallback onSelectOcr;
  final VoidCallback onSelectDescribe;
  final VoidCallback onSelectVoice;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onOcr,
    required VoidCallback onDescribe,
    required VoidCallback onVoice,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => AttachmentSheet(
        onSelectOcr: () {
          Navigator.of(sheetContext).pop();
          onOcr();
        },
        onSelectDescribe: () {
          Navigator.of(sheetContext).pop();
          onDescribe();
        },
        onSelectVoice: () {
          Navigator.of(sheetContext).pop();
          onVoice();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lampirkan ke AI',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Media hanya dikirim ke Gemini setelah kamu menyetujui pratinjau.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            _MediaTile(
              key: const Key('option-ocr'),
              icon: Icons.document_scanner_outlined,
              title: 'Ekstrak teks (OCR)',
              subtitle: 'Ubah foto dokumen atau pengumuman menjadi teks',
              onTap: onSelectOcr,
            ),
            const SizedBox(height: 8),
            _MediaTile(
              key: const Key('option-describe'),
              icon: Icons.image_search_rounded,
              title: 'Deskripsikan gambar',
              subtitle: 'Image understanding untuk bantuan aksesibilitas',
              onTap: onSelectDescribe,
            ),
            const SizedBox(height: 8),
            _MediaTile(
              key: const Key('option-voice'),
              icon: Icons.mic_none_rounded,
              title: 'Rekam suara (Speech-to-Text)',
              subtitle: 'Ubah ucapan menjadi draf teks di kolom input',
              onTap: onSelectVoice,
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: const Color(0xFFF3FAF8),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.8,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.hintColor,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
