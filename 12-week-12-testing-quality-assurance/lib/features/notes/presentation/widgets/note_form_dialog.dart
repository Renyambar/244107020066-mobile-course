import 'package:flutter/material.dart';

/// Data mentah dari form tambah catatan (belum divalidasi domain).
class NoteDraft {
  const NoteDraft({required this.title, required this.body});

  final String title;
  final String body;
}

/// Dialog tambah catatan. Widget ini hanya mengumpulkan input; validasi dan
/// penyimpanan tetap dilakukan use case `AddNote` lewat provider.
class NoteFormDialog extends StatefulWidget {
  const NoteFormDialog({super.key});

  static Future<NoteDraft?> show(BuildContext context) {
    return showDialog<NoteDraft>(
      context: context,
      builder: (_) => const NoteFormDialog(),
    );
  }

  @override
  State<NoteFormDialog> createState() => _NoteFormDialogState();
}

class _NoteFormDialogState extends State<NoteFormDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  String? _titleError;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() {
        _titleError = 'Judul catatan tidak boleh kosong';
      });
      return;
    }
    Navigator.of(context)
        .pop(NoteDraft(title: title, body: _bodyController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catatan baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('note-title-field'),
              controller: _titleController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (value) {
                if (_titleError != null && value.trim().isNotEmpty) {
                  setState(() => _titleError = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Judul',
                hintText: 'mis. Belanja mingguan',
                errorText: _titleError,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('note-body-field'),
              controller: _bodyController,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Isi catatan',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('cancel-note-button'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          key: const Key('save-note-button'),
          onPressed: _submit,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: const Text('Simpan'),
        ),
      ],
    );
  }
}
