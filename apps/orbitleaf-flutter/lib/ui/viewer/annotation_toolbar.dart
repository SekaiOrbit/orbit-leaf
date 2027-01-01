import 'dart:convert';

import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';

/// Lightweight annotation & quick-edit bar for the active document tab.
class AnnotationToolbar extends StatelessWidget {
  const AnnotationToolbar({super.key, required this.controller});

  final AppController controller;

  Future<void> _addNote(BuildContext context) async {
    final tab = controller.activeTab;
    if (tab == null) return;
    final textController = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Note'),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter comment or annotation...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textController.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (note == null || note.isEmpty) return;

    await controller.bridge.execute(
      'comment_add',
      jsonEncode({
        'doc': tab.document.id,
        'page': tab.currentPage + 1,
        'kind': 'note',
        'contents': note,
      }),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Note added to page ${tab.currentPage + 1}')),
    );
  }

  Future<void> _saveDoc(BuildContext context) async {
    final tab = controller.activeTab;
    if (tab == null) return;
    await controller.bridge.execute(
      'doc_save',
      jsonEncode({'doc': tab.document.id}),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Document saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Material(
      color: c.surfaceRaised,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton.icon(
              onPressed: () => _addNote(context),
              icon: Icon(Icons.sticky_note_2_outlined, size: 18, color: c.accent),
              label: Text('Note', style: TextStyle(color: c.text, fontSize: 12)),
            ),
            TextButton.icon(
              onPressed: () async {
                final tab = controller.activeTab;
                if (tab == null) return;
                await controller.bridge.execute(
                  'page_rotate',
                  jsonEncode({
                    'doc': tab.document.id,
                    'page': tab.currentPage + 1,
                    'angle': 90,
                  }),
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Rotated page ${tab.currentPage + 1}'),
                  ),
                );
              },
              icon: Icon(Icons.rotate_right, size: 18, color: c.accent),
              label: Text('Rotate', style: TextStyle(color: c.text, fontSize: 12)),
            ),
            TextButton.icon(
              onPressed: () => _saveDoc(context),
              icon: Icon(Icons.save_outlined, size: 18, color: c.accent),
              label: Text('Save', style: TextStyle(color: c.text, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}
