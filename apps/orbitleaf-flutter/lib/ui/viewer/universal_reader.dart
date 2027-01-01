import 'package:flutter/material.dart';

import '../../models/document_models.dart';
import '../../theme/pdf_theme.dart';

/// Reflowable reader for EPUB/DOCX/ODT/PPTX/ODP/MD/TXT and grid viewer for XLSX/ODS/CSV.
class UniversalReader extends StatefulWidget {
  const UniversalReader({
    super.key,
    required this.document,
    required this.currentPage,
    required this.nightMode,
    required this.onSectionChanged,
  });

  final UniversalDocument document;
  final int currentPage;
  final bool nightMode;
  final ValueChanged<int> onSectionChanged;

  @override
  State<UniversalReader> createState() => _UniversalReaderState();
}

class _UniversalReaderState extends State<UniversalReader> {
  double _fontSize = 16;
  int _sheetIndex = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final bg = widget.nightMode ? const Color(0xFF121212) : c.surface;
    final fg = widget.nightMode ? const Color(0xFFE8E8E8) : c.text;

    if (widget.document.sheets.isNotEmpty) {
      final sheets = widget.document.sheets;
      final idx = _sheetIndex.clamp(0, sheets.length - 1);
      final sheet = sheets[idx];
      final maxCols = sheet.rows.fold<int>(
        1,
        (m, r) => r.length > m ? r.length : m,
      );

      return Container(
        color: bg,
        child: Column(
          children: [
            if (sheets.length > 1)
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: sheets.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(sheets[i].name),
                      selected: i == idx,
                      onSelected: (_) => setState(() => _sheetIndex = i),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SingleChildScrollView(
                  child: DataTable(
                    headingTextStyle: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                    dataTextStyle: TextStyle(color: fg),
                    columns: List.generate(
                      maxCols,
                      (col) => DataColumn(
                        label: Text(
                          sheet.rows.isNotEmpty && col < sheet.rows.first.length
                              ? sheet.rows.first[col]
                              : 'Col ${col + 1}',
                        ),
                      ),
                    ),
                    rows: sheet.rows.skip(1).map((row) {
                      return DataRow(
                        cells: List.generate(
                          maxCols,
                          (col) => DataCell(
                            Text(col < row.length ? row[col] : ''),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final chapters = widget.document.chapters;
    if (chapters.isEmpty) {
      return Container(
        color: bg,
        child: Center(
          child: Text('Empty document', style: TextStyle(color: fg)),
        ),
      );
    }

    final idx = widget.currentPage.clamp(0, chapters.length - 1);
    final chapter = chapters[idx];

    return Container(
      color: bg,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    chapter.title,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Decrease font size',
                  icon: Icon(Icons.text_decrease, color: fg, size: 18),
                  onPressed: () =>
                      setState(() => _fontSize = (_fontSize - 2).clamp(12, 28)),
                ),
                IconButton(
                  tooltip: 'Increase font size',
                  icon: Icon(Icons.text_increase, color: fg, size: 18),
                  onPressed: () =>
                      setState(() => _fontSize = (_fontSize + 2).clamp(12, 28)),
                ),
              ],
            ),
          ),
          Divider(color: c.divider, height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SelectableText(
                chapter.text,
                style: TextStyle(
                  color: fg,
                  fontSize: _fontSize,
                  height: 1.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
