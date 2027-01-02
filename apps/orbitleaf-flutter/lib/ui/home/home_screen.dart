import 'package:flutter/material.dart';

import '../../models/document_models.dart';
import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';
import '../tools/pdf_tools_screen.dart';

/// Home shell with 4 bottom tabs: Home, Files, Tools, Profile.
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
            tooltip: 'Search',
            icon: Icon(Icons.search, color: c.icon),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _SearchPage(controller: controller),
                ),
              );
            },
          ),
        ],
      ),
      body: switch (tab) {
        HomeTab.home => _HomeBody(controller: controller),
        HomeTab.files => _FilesBody(controller: controller),
        HomeTab.tools => _ToolsBody(controller: controller),
        HomeTab.profile => _ProfileBody(controller: controller),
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
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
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

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    const tools = PdfToolKind.values;
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemCount: tools.length,
      itemBuilder: (context, index) {
        final kind = tools[index];
        return Material(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showPdfToolSheet(context, controller, kind),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(kind.icon, color: c.accent, size: 26),
                  const SizedBox(height: 10),
                  Text(
                    kind.title,
                    style: TextStyle(
                      color: c.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    kind.subtitle,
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

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 26,
            backgroundColor: c.accent.withValues(alpha: 0.16),
            child: Icon(Icons.person, color: c.accent, size: 28),
          ),
          title: Text(
            'OrbitLeaf Reader',
            style: TextStyle(
              color: c.text,
              fontWeight: FontWeight.w600,
              fontSize: 17,
            ),
          ),
          subtitle: Text(
            '${controller.tabs.length} open • ${controller.recentFiles.length} recent documents',
            style: TextStyle(color: c.textSecondary, fontSize: 13),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Appearance',
          style: TextStyle(
            color: c.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<ThemeChoice>(
          segments: const [
            ButtonSegment(value: ThemeChoice.system, label: Text('System')),
            ButtonSegment(value: ThemeChoice.light, label: Text('Light')),
            ButtonSegment(value: ThemeChoice.dark, label: Text('Dark')),
          ],
          selected: {controller.themeChoice},
          onSelectionChanged: (sel) => controller.setThemeChoice(sel.first),
        ),
      ],
    );
  }
}

class _SearchPage extends StatefulWidget {
  const _SearchPage({required this.controller});
  final AppController controller;

  @override
  State<_SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<_SearchPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final q = _query.trim().toLowerCase();
    final matches = widget.controller.recentFiles
        .where((f) => q.isEmpty || f.name.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      backgroundColor: c.home,
      appBar: AppBar(
        backgroundColor: c.surface,
        foregroundColor: c.text,
        elevation: 0,
        title: TextField(
          autofocus: true,
          style: TextStyle(color: c.text),
          decoration: InputDecoration(
            hintText: 'Search documents...',
            hintStyle: TextStyle(color: c.textSecondary),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: matches.isEmpty
          ? Center(
              child: Text(
                'No matching documents',
                style: TextStyle(color: c.textSecondary),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: matches.length,
              itemBuilder: (context, index) {
                final f = matches[index];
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
                    'Progress: ${(f.progress * 100).round()}%',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.controller.openPath(f.location);
                  },
                );
              },
            ),
    );
  }
}
