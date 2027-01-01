import 'package:flutter/material.dart';

import '../../models/document_models.dart';
import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';
import 'annotation_toolbar.dart';
import 'page_canvas.dart';
import 'universal_reader.dart';

/// Multi-tab document viewer with interactive page canvas, TOC drawer,
/// night mode, and live reading-progress bar.
class ViewerScreen extends StatefulWidget {
  const ViewerScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showAnnotate = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final c = context.pdfColors;
    final active = controller.activeTab;
    if (active == null) {
      return const SizedBox.shrink();
    }
    final doc = active.document;
    final pct = (active.progressFraction * 100).round();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: c.desk,
      endDrawer: _OutlineDrawer(controller: controller),
      appBar: AppBar(
        backgroundColor: c.surface,
        foregroundColor: c.text,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Home',
          onPressed: controller.returnHome,
        ),
        title: Text(
          doc.name,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Annotate & edit',
            icon: Icon(
              _showAnnotate ? Icons.edit : Icons.edit_outlined,
              color: _showAnnotate ? c.accent : c.icon,
            ),
            onPressed: () => setState(() => _showAnnotate = !_showAnnotate),
          ),
          IconButton(
            tooltip: 'Night reading mode',
            icon: Icon(
              controller.nightMode
                  ? Icons.dark_mode
                  : Icons.dark_mode_outlined,
              color: controller.nightMode ? c.accent : c.icon,
            ),
            onPressed: controller.toggleNightMode,
          ),
          IconButton(
            tooltip: 'Table of contents',
            icon: Icon(Icons.toc, color: c.icon),
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(42),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: controller.tabs.length,
                  itemBuilder: (context, index) {
                    final tab = controller.tabs[index];
                    final selected = index == controller.activeTabIndex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6, bottom: 4),
                      child: InputChip(
                        selected: selected,
                        selectedColor: c.pressed,
                        backgroundColor: c.surfaceRaised,
                        label: Text(
                          tab.document.name,
                          style: TextStyle(color: c.text, fontSize: 12),
                        ),
                        onPressed: () => controller.switchTab(index),
                        onDeleted: () => controller.closeTab(index),
                        deleteIconColor: c.textSecondary,
                      ),
                    );
                  },
                ),
              ),
              LinearProgressIndicator(
                value: active.progressFraction,
                backgroundColor: c.surfaceRaised,
                color: c.accent,
                minHeight: 3,
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (_showAnnotate && doc.format == DocumentFormat.pdf)
            AnnotationToolbar(controller: controller),
          Expanded(
            child: doc.format == DocumentFormat.pdf
                ? PageCanvas(
                    bridge: controller.bridge,
                    tab: active,
                    nightMode: controller.nightMode,
                    onPageChanged: (page) =>
                        controller.updateProgress(page: page),
                  )
                : UniversalReader(
                    document: controller.activeUniversal ??
                        UniversalDocument(
                          title: doc.name,
                          format: doc.format.badge,
                        ),
                    currentPage: active.currentPage,
                    nightMode: controller.nightMode,
                    onSectionChanged: (page) =>
                        controller.updateProgress(page: page),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        color: c.navBand,
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous page',
              onPressed: active.currentPage > 0
                  ? () => controller.updateProgress(page: active.currentPage - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Center(
                child: Text(
                  'Page ${active.currentPage + 1} of ${doc.pageCount} • $pct%',
                  style: TextStyle(
                    color: c.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next page',
              onPressed: active.currentPage + 1 < doc.pageCount
                  ? () => controller.updateProgress(page: active.currentPage + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlineDrawer extends StatelessWidget {
  const _OutlineDrawer({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final outline = controller.activeOutline;
    return Drawer(
      backgroundColor: c.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Table of Contents',
                style: TextStyle(
                  color: c.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Divider(color: c.divider, height: 1),
            if (outline.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    'No bookmarks in this document',
                    style: TextStyle(color: c.textSecondary),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: outline.length,
                  itemBuilder: (context, index) {
                    final entry = outline[index];
                    return ListTile(
                      contentPadding: EdgeInsets.only(
                        left: 16.0 + entry.level * 16.0,
                        right: 16,
                      ),
                      title: Text(
                        entry.title,
                        style: TextStyle(color: c.text, fontSize: 14),
                      ),
                      trailing: entry.page != null
                          ? Text(
                              '${entry.page! + 1}',
                              style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 12,
                              ),
                            )
                          : null,
                      onTap: entry.page != null
                          ? () {
                              controller.updateProgress(page: entry.page);
                              Navigator.of(context).pop();
                            }
                          : null,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
