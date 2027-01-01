import 'package:flutter/material.dart';

import '../../models/document_models.dart';
import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';

/// Home shell with 4 bottom tabs: Home, Files, Tools, Search (mirrors HomeScreen.kt).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final tab = controller.homeTab;

    return Scaffold(
      backgroundColor: c.home,
      appBar: AppBar(
        backgroundColor: c.surface,
        foregroundColor: c.text,
        elevation: 0,
        title: Text(
          tab.label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 20),
        ),
        actions: [
          if (controller.tabs.isNotEmpty)
            TextButton.icon(
              onPressed: controller.openViewer,
              icon: Icon(Icons.tab, color: c.accent, size: 18),
              label: Text(
                '${controller.tabs.length} open',
                style: TextStyle(color: c.accent),
              ),
            ),
          IconButton(
            tooltip: 'Toggle theme',
            icon: Icon(
              c.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              color: c.icon,
            ),
            onPressed: () {
              controller.setThemeChoice(
                c.dark ? ThemeChoice.light : ThemeChoice.dark,
              );
            },
          ),
        ],
      ),
      body: switch (tab) {
        HomeTab.home => _HomeBody(controller: controller),
        HomeTab.files => _FilesBody(controller: controller),
        HomeTab.tools => _ToolsBody(controller: controller),
        HomeTab.search => _SearchBody(controller: controller),
      },
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: c.button,
        foregroundColor: Colors.white,
        onPressed: controller.pickAndOpenFile,
        icon: const Icon(Icons.folder_open),
        label: const Text('Open'),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: c.navBand,
        selectedIndex: tab.index,
        onDestinationSelected: (i) =>
            controller.selectHomeTab(HomeTab.values[i]),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Files',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build),
            label: 'Tools',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final openTabs = controller.tabs;
    final recents = controller.recentFiles;

    if (openTabs.isEmpty && recents.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/logo/orbitleaf-logo.png',
                  width: 88,
                  height: 88,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No open documents',
                style: TextStyle(
                  color: c.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap Open to read PDFs and documents with multi-tab progress.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (openTabs.isNotEmpty) ...[
          Text(
            'Open Tabs',
            style: TextStyle(
              color: c.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(openTabs.length, (index) {
            final tab = openTabs[index];
            final pct = (tab.progressFraction * 100).round();
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: c.red.withValues(alpha: 0.14),
                child: Text(
                  tab.document.format.badge,
                  style: TextStyle(
                    color: c.red,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Text(tab.document.name, style: TextStyle(color: c.text)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Page ${tab.currentPage + 1} of ${tab.document.pageCount} • $pct%',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: tab.progressFraction,
                    backgroundColor: c.surfaceRaised,
                    color: c.accent,
                    minHeight: 3,
                  ),
                ],
              ),
              trailing: IconButton(
                icon: Icon(Icons.close, color: c.textSecondary, size: 18),
                onPressed: () => controller.closeTab(index),
              ),
              onTap: () => controller.switchTab(index),
            );
          }),
          const SizedBox(height: 16),
        ],
        if (recents.isNotEmpty) ...[
          Text(
            'Recent',
            style: TextStyle(
              color: c.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          ...recents.map((f) {
            final pct = (f.progress * 100).round();
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: c.surfaceRaised,
                child: Text(
                  f.format.badge,
                  style: TextStyle(
                    color: c.red,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Text(f.name, style: TextStyle(color: c.text)),
              subtitle: Text(
                'Progress: $pct%',
                style: TextStyle(color: c.textSecondary, fontSize: 12),
              ),
              trailing: IconButton(
                icon: Icon(
                  f.starred ? Icons.star : Icons.star_border,
                  color: f.starred ? c.accent : c.textSecondary,
                ),
                onPressed: () => controller.toggleStar(f.key),
              ),
              onTap: () => controller.openPath(f.location),
            );
          }),
        ],
      ],
    );
  }
}

class _FilesBody extends StatelessWidget {
  const _FilesBody({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Center(
      child: ElevatedButton.icon(
        onPressed: controller.pickAndOpenFile,
        icon: const Icon(Icons.folder_open),
        label: Text(
          'Browse Device Storage',
          style: TextStyle(color: c.onAccent),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
        ),
      ),
    );
  }
}

class _ToolsBody extends StatelessWidget {
  const _ToolsBody({required this.controller});
  final AppController controller;

  static const _tools = [
    ('Compress PDF', Icons.compress, 'Reduce file size'),
    ('Organize Pages', Icons.view_module_outlined, 'Reorder, rotate, delete'),
    ('PDF to Image', Icons.image_outlined, 'Export pages as PNG/JPG'),
    ('Image to PDF', Icons.picture_as_pdf_outlined, 'Combine images into PDF'),
    ('Merge PDFs', Icons.call_merge, 'Combine multiple documents'),
    ('Split PDF', Icons.call_split, 'Extract page ranges'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemCount: _tools.length,
      itemBuilder: (context, index) {
        final (title, icon, subtitle) = _tools[index];
        return Material(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$title — coming in next step')),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: c.accent, size: 26),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: TextStyle(
                      color: c.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: c.textSecondary, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SearchBody extends StatelessWidget {
  const _SearchBody({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search documents and text...',
          prefixIcon: Icon(Icons.search, color: c.icon),
          filled: true,
          fillColor: c.surfaceRaised,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
