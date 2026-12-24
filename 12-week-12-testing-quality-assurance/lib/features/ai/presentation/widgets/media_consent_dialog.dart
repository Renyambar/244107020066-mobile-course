import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Dialog persetujuan sebelum gambar/audio dikirim ke penyedia AI.
Future<bool> showMediaConsentDialog(
  BuildContext context, {
  required String title,
  required String message,
  Uint8List? imageBytes,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  imageBytes,
                  height: 150,
                  width: 240,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 110,
                    alignment: Alignment.center,
                    color: const Color(0xFFF3FAF8),
                    child: const Icon(Icons.image_outlined, size: 36),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(message),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Kirim'),
        ),
      ],
    ),
  );
  return result ?? false;
}
