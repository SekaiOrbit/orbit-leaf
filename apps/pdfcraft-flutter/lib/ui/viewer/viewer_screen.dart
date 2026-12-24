import 'package:flutter/material.dart';

import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';

/// Multi-tab document viewer shell (Step 1: tab bar, progress bar, page controls).
class ViewerScreen extends StatelessWidget {
  const ViewerScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final active = controller.activeTab;
    if (active == null) {
      return const SizedBox.shrink();
    }
    final doc = active.document;

    return Scaffold(
      backgroundColor: c.desk,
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
      body: Center(
        child: Card(
          color: c.surface,
          elevation: 2,
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Page ${active.currentPage + 1} of ${doc.pageCount}',
                  style: TextStyle(
                    color: c.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Format: ${doc.format.badge} • Progress: ${(active.progressFraction * 100).round()}%',
                  style: TextStyle(color: c.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: active.currentPage > 0
                          ? () => controller.updateProgress(
                                page: active.currentPage - 1,
                              )
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      onPressed: active.currentPage + 1 < doc.pageCount
                          ? () => controller.updateProgress(
                                page: active.currentPage + 1,
                              )
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
