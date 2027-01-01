import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';

enum PdfToolKind {
  compress('Compress PDF', Icons.compress, 'Reduce file size'),
  organize('Organize Pages', Icons.view_module_outlined, 'Rotate or delete pages'),
  pdfToImage('PDF to Image', Icons.image_outlined, 'Export pages as PNG/JPG'),
  imageToPdf('Image to PDF', Icons.picture_as_pdf_outlined, 'Combine images into PDF'),
  merge('Merge PDFs', Icons.call_merge, 'Combine multiple documents'),
  split('Split PDF', Icons.call_split, 'Extract page ranges');

  const PdfToolKind(this.title, this.icon, this.subtitle);
  final String title;
  final IconData icon;
  final String subtitle;
}

/// Opens the interactive tool dialog/sheet for [kind].
Future<void> showPdfToolSheet(
  BuildContext context,
  AppController controller,
  PdfToolKind kind,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _PdfToolSheet(controller: controller, kind: kind),
  );
}

class _PdfToolSheet extends StatefulWidget {
  const _PdfToolSheet({required this.controller, required this.kind});
  final AppController controller;
  final PdfToolKind kind;

  @override
  State<_PdfToolSheet> createState() => _PdfToolSheetState();
}

class _PdfToolSheetState extends State<_PdfToolSheet> {
  String _quality = 'medium';
  String _imageFormat = 'png';
  final _rangeController = TextEditingController(text: '1-3');
  int _selectedPage = 1;
  bool _running = false;
  String? _result;

  @override
  void dispose() {
    _rangeController.dispose();
    super.dispose();
  }

  Future<void> _runTool() async {
    setState(() {
      _running = true;
      _result = null;
    });
    try {
      final activeDoc = widget.controller.activeTab?.document;
      late final String tool;
      late final Map<String, dynamic> args;

      switch (widget.kind) {
        case PdfToolKind.compress:
          if (activeDoc == null) {
            throw StateError('Open a PDF first to compress it.');
          }
          tool = 'doc_compress';
          args = {'doc': activeDoc.id, 'preset': _quality};
        case PdfToolKind.organize:
          if (activeDoc == null) {
            throw StateError('Open a PDF first to organize pages.');
          }
          tool = 'page_rotate';
          args = {'doc': activeDoc.id, 'page': _selectedPage, 'angle': 90};
        case PdfToolKind.pdfToImage:
          if (activeDoc == null) {
            throw StateError('Open a PDF first to export images.');
          }
          tool = 'export_images';
          args = {'doc': activeDoc.id, 'format': _imageFormat, 'dpi': 150};
        case PdfToolKind.imageToPdf:
          final picked = await FilePicker.platform.pickFiles(
            allowMultiple: true,
            type: FileType.image,
          );
          final paths = picked?.files.map((f) => f.path).whereType<String>().toList() ?? [];
          if (paths.isEmpty) {
            setState(() => _running = false);
            return;
          }
          tool = 'doc_create_from_images';
          args = {'images': paths};
        case PdfToolKind.merge:
          final picked = await FilePicker.platform.pickFiles(
            allowMultiple: true,
            type: FileType.custom,
            allowedExtensions: const ['pdf'],
          );
          final paths = picked?.files.map((f) => f.path).whereType<String>().toList() ?? [];
          if (paths.length < 2) {
            throw StateError('Select at least 2 PDF files to merge.');
          }
          tool = 'doc_merge';
          args = {'paths': paths};
        case PdfToolKind.split:
          if (activeDoc == null) {
            throw StateError('Open a PDF first to split it.');
          }
          tool = 'doc_split';
          args = {'doc': activeDoc.id, 'ranges': _rangeController.text.trim()};
      }

      final out = await widget.controller.bridge.execute(tool, jsonEncode(args));
      if (!mounted) return;
      setState(() {
        _result = 'Completed ($tool): $out';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _result = e.toString();
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final activeDoc = widget.controller.activeTab?.document;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.kind.icon, color: c.accent),
              const SizedBox(width: 10),
              Text(
                widget.kind.title,
                style: TextStyle(
                  color: c.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (activeDoc != null)
            Text(
              'Active document: ${activeDoc.name}',
              style: TextStyle(color: c.textSecondary, fontSize: 12),
            ),
          const SizedBox(height: 16),
          if (widget.kind == PdfToolKind.compress)
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'low', label: Text('Low')),
                ButtonSegment(value: 'medium', label: Text('Balanced')),
                ButtonSegment(value: 'high', label: Text('Max')),
              ],
              selected: {_quality},
              onSelectionChanged: (v) => setState(() => _quality = v.first),
            ),
          if (widget.kind == PdfToolKind.pdfToImage)
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'png', label: Text('PNG')),
                ButtonSegment(value: 'jpg', label: Text('JPEG')),
              ],
              selected: {_imageFormat},
              onSelectionChanged: (v) => setState(() => _imageFormat = v.first),
            ),
          if (widget.kind == PdfToolKind.organize)
            Row(
              children: [
                Text('Page to rotate 90°:', style: TextStyle(color: c.text)),
                const SizedBox(width: 12),
                DropdownButton<int>(
                  value: _selectedPage.clamp(1, (activeDoc?.pageCount ?? 1).clamp(1, 9999)),
                  items: List.generate(
                    (activeDoc?.pageCount ?? 1).clamp(1, 200),
                    (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
                  ),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedPage = v);
                  },
                ),
              ],
            ),
          if (widget.kind == PdfToolKind.split)
            TextField(
              controller: _rangeController,
              decoration: const InputDecoration(
                labelText: 'Page ranges (e.g. 1-3, 5)',
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 16),
          if (_result != null) ...[
            Text(
              _result!,
              style: TextStyle(color: c.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _running ? null : _runTool,
              child: _running
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('Run ${widget.kind.title}'),
            ),
          ),
        ],
      ),
    );
  }
}
