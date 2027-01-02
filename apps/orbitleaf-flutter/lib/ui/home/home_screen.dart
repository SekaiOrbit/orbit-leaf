import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/document_models.dart';
import '../../state/app_controller.dart';
import '../../theme/pdf_theme.dart';
import '../hub/hub_category_page.dart';
import '../tools/pdf_tools_screen.dart';

/// Home shell with 4 bottom tabs: Home, Hub, Tools, Profile.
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
        HomeTab.hub => _HubBody(controller: controller),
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
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub),
            label: 'Hub',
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

class _HubBody extends StatelessWidget {
  const _HubBody({required this.controller});
  final AppController controller;

  IconData _iconForCategory(FeedCategory cat) => switch (cat) {
        FeedCategory.feed => Icons.rss_feed,
        FeedCategory.news => Icons.newspaper_outlined,
        FeedCategory.manga => Icons.auto_stories_outlined,
        FeedCategory.novel => Icons.menu_book_outlined,
        FeedCategory.pdf => Icons.picture_as_pdf_outlined,
        FeedCategory.wiki => Icons.public_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final enabled = controller.enabledFeedSources;
    final visibleCategories = FeedCategory.values
        .where((cat) => controller.isCategoryEnabled(cat))
        .toList();

    if (visibleCategories.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.hub_outlined, size: 52, color: c.accent),
              const SizedBox(height: 12),
              Text(
                'No Hub categories enabled',
                style: TextStyle(
                  color: c.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Turn on a category in Profile → Feed to show it here. Categories that are off never appear in Hub.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _FeedSettingsPage(controller: controller),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: c.accent,
                  foregroundColor: c.onAccent,
                ),
                icon: const Icon(Icons.rss_feed, size: 18),
                label: const Text('Feed Settings'),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.3,
      ),
      itemCount: visibleCategories.length,
      itemBuilder: (context, index) {
        final cat = visibleCategories[index];
        final count = enabled.where((s) => s.category == cat).length;
        return Material(
          color: c.surfaceRaised,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HubCategoryPage(
                    controller: controller,
                    category: cat,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.accent.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_iconForCategory(cat), color: c.accent, size: 22),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    cat.label,
                    style: TextStyle(
                      color: c.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    count == 0 ? 'No active sources' : '$count active',
                    style: TextStyle(color: c.textSecondary, fontSize: 12),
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

  Future<void> _editUsername(BuildContext context) async {
    final textCtrl = TextEditingController(text: controller.username);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Username'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          maxLength: 32,
          decoration: const InputDecoration(hintText: 'Enter your name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textCtrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (updated != null && updated.isNotEmpty) {
      controller.setUsername(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    final avatarPath = controller.avatarPath;
    final hasAvatar = avatarPath != null && File(avatarPath).existsSync();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: c.surfaceRaised,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: controller.pickAvatar,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: c.accent.withValues(alpha: 0.16),
                            backgroundImage:
                                hasAvatar ? FileImage(File(avatarPath)) : null,
                            child: hasAvatar
                                ? null
                                : Icon(Icons.person, color: c.accent, size: 32),
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: CircleAvatar(
                              radius: 12,
                              backgroundColor: c.accent,
                              child: const Icon(
                                Icons.camera_alt,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Local Account',
                            style: TextStyle(
                              color: c.accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            controller.username,
                            style: TextStyle(
                              color: c.text,
                              fontWeight: FontWeight.w600,
                              fontSize: 18,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${controller.tabs.length} open • ${controller.recentFiles.length} recent',
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit username',
                      icon: Icon(Icons.edit_outlined, color: c.icon, size: 20),
                      onPressed: () => _editUsername(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: controller.pickAvatar,
                      icon: const Icon(Icons.photo_outlined, size: 16),
                      label: const Text('Change Photo'),
                    ),
                    if (hasAvatar) ...[
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: controller.clearAvatar,
                        child: const Text('Reset Photo'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: c.surfaceRaised,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: c.accent.withValues(alpha: 0.35)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: c.accent.withValues(alpha: 0.16),
                      child: Icon(
                        Icons.workspace_premium_outlined,
                        color: c.accent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OrbitLeaf Pro',
                            style: TextStyle(
                              color: c.text,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Free Plan • Upgrade coming soon',
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'PRO',
                        style: TextStyle(
                          color: c.accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Unlock batch PDF tools, cloud backup, and extra reader themes.',
                  style: TextStyle(color: c.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('OrbitLeaf Pro subscriptions coming soon.'),
                        ),
                      );
                    },
                    child: const Text('Upgrade to Pro'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _GroupedMenuCard(
          items: [
            _MenuItemData(
              icon: Icons.settings_outlined,
              title: 'Settings',
              subtitle: 'Theme (${controller.themeChoice.name}) • Reading • Storage',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _ProfileSettingsPage(controller: controller),
                  ),
                );
              },
            ),
            _MenuItemData(
              icon: Icons.sync,
              title: 'Sync',
              subtitle: controller.isWebDavConnected
                  ? 'WebDAV connected (${controller.webDavUsername})'
                  : 'WebDAV • Google Drive • MEGA',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _SyncSettingsPage(controller: controller),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _GroupedMenuCard(
          items: [
            _MenuItemData(
              icon: Icons.rss_feed,
              title: 'Feed',
              subtitle:
                  '${controller.enabledFeedSources.length} active • Add RSS, manga, novel, PDF links',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _FeedSettingsPage(controller: controller),
                  ),
                );
              },
            ),
            _MenuItemData(
              icon: Icons.memory_outlined,
              title: 'Models',
              subtitle: 'Text to Voice • AI Assistant • Translate • OCR',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const _ModelsSettingsPage(),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        _GroupedMenuCard(
          items: [
            _MenuItemData(
              icon: Icons.backup_outlined,
              title: 'Backup & Restore',
              subtitle: 'Local backup & restore coming soon',
              onTap: () => _showComingSoon(context, 'Backup & Restore'),
            ),
            _MenuItemData(
              icon: Icons.arrow_circle_up_outlined,
              title: 'Updates',
              subtitle: "You're up to date",
              onTap: () => _showComingSoon(context, 'Updates'),
            ),
            _MenuItemData(
              icon: Icons.info_outline,
              title: 'About',
              subtitle: 'OrbitLeaf • v0.1.0',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'OrbitLeaf',
                  applicationVersion: '0.1.0',
                  applicationLegalese:
                      'Permissively licensed document reader & PDF tools.',
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature coming soon.')),
    );
  }
}

class _MenuItemData {
  const _MenuItemData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
}

class _GroupedMenuCard extends StatelessWidget {
  const _GroupedMenuCard({required this.items});
  final List<_MenuItemData> items;

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceRaised,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 72,
                color: c.textSecondary.withValues(alpha: 0.14),
              ),
            InkWell(
              onTap: items[i].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: c.accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(items[i].icon, color: c.accent, size: 22),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].title,
                            style: TextStyle(
                              color: c.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].subtitle,
                            style: TextStyle(
                              color: c.textSecondary,
                              fontSize: 12.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (items[i].trailing != null) ...[
                      items[i].trailing!,
                      const SizedBox(width: 8),
                    ],
                    Icon(
                      Icons.chevron_right,
                      color: c.textSecondary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileSettingsPage extends StatelessWidget {
  const _ProfileSettingsPage({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final c = context.pdfColors;
        return Scaffold(
          backgroundColor: c.home,
          appBar: AppBar(
            backgroundColor: c.home,
            foregroundColor: c.text,
            elevation: 0,
            title: const Text(
              'Settings',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _GroupedMenuCard(
                items: [
                  _MenuItemData(
                    icon: Icons.palette_outlined,
                    title: 'Theme',
                    subtitle: switch (controller.themeChoice) {
                      ThemeChoice.system => 'Follows the system',
                      ThemeChoice.light => 'Light mode',
                      ThemeChoice.dark => 'Dark mode',
                    },
                    onTap: () {
                      final next = switch (controller.themeChoice) {
                        ThemeChoice.system => ThemeChoice.dark,
                        ThemeChoice.dark => ThemeChoice.light,
                        ThemeChoice.light => ThemeChoice.system,
                      };
                      controller.setThemeChoice(next);
                    },
                  ),
                  _MenuItemData(
                    icon: Icons.menu_book_outlined,
                    title: 'Reading',
                    subtitle: 'Progress saving • Pinch to zoom • Night mode',
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _GroupedMenuCard(
                items: [
                  _MenuItemData(
                    icon: Icons.storage_outlined,
                    title: 'Storage',
                    subtitle: '${controller.recentFiles.length} recent documents',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        );
      },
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

class _FeedSettingsPage extends StatelessWidget {
  const _FeedSettingsPage({required this.controller});
  final AppController controller;

  Future<void> _showAddLinkDialog(BuildContext context) async {
    final urlCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    FeedCategory? selectedCategory;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Feed or Link'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: urlCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Link URL *',
                    hintText: 'https://example.com/feed.xml',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Name (optional)',
                    hintText: 'Auto-detected from link if empty',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<FeedCategory?>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<FeedCategory?>(
                      value: null,
                      child: Text('Auto (let app decide)'),
                    ),
                    ...FeedCategory.values.map(
                      (cat) => DropdownMenuItem<FeedCategory?>(
                        value: cat,
                        child: Text(cat.label),
                      ),
                    ),
                  ],
                  onChanged: (val) =>
                      setDialogState(() => selectedCategory = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    final rawUrl = urlCtrl.text.trim();
    final rawName = nameCtrl.text.trim();
    urlCtrl.dispose();
    nameCtrl.dispose();

    if (confirmed == true && rawUrl.isNotEmpty) {
      controller.addCustomFeed(
        url: rawUrl,
        name: rawName.isEmpty ? null : rawName,
        category: selectedCategory,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final c = context.pdfColors;
        final sources = controller.feedSources;

        return Scaffold(
          backgroundColor: c.home,
          appBar: AppBar(
            backgroundColor: c.home,
            foregroundColor: c.text,
            elevation: 0,
            title: const Text(
              'Feed',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
            ),
            actions: [
              IconButton(
                tooltip: 'Add link',
                icon: Icon(Icons.add, color: c.accent, size: 26),
                onPressed: () => _showAddLinkDialog(context),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'All built-in sources are off by default. Enable a starter source or tap + to add your own RSS, manga, novel, wiki, or PDF link.',
                style: TextStyle(color: c.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 16),
              for (final cat in FeedCategory.values) ...[
                if (sources.any((s) => s.category == cat)) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            cat.label,
                            style: TextStyle(
                              color: c.accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          controller.isCategoryEnabled(cat)
                              ? 'Shown in Hub'
                              : 'Hidden in Hub',
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Switch(
                          value: controller.isCategoryEnabled(cat),
                          onChanged: (v) => controller.toggleCategory(cat, v),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: c.surfaceRaised,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (final entry in sources
                            .where((s) => s.category == cat)
                            .toList()
                            .asMap()
                            .entries) ...[
                          if (entry.key > 0)
                            Divider(
                              height: 1,
                              thickness: 1,
                              indent: 16,
                              color: c.textSecondary.withValues(alpha: 0.14),
                            ),
                          SwitchListTile(
                            value: entry.value.enabled,
                            onChanged: (v) =>
                                controller.toggleFeedSource(entry.value.id, v),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.value.name,
                                    style: TextStyle(
                                      color: c.text,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (entry.value.isCustom)
                                  IconButton(
                                    tooltip: 'Remove link',
                                    icon: Icon(
                                      Icons.delete_outline,
                                      color: c.textSecondary,
                                      size: 18,
                                    ),
                                    onPressed: () => controller
                                        .removeCustomFeed(entry.value.id),
                                  ),
                              ],
                            ),
                            subtitle: Text(
                              '${entry.value.author} • ${entry.value.license}\n${entry.value.url}',
                              style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 11.5,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            isThreeLine: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SyncSettingsPage extends StatefulWidget {
  const _SyncSettingsPage({required this.controller});
  final AppController controller;

  @override
  State<_SyncSettingsPage> createState() => _SyncSettingsPageState();
}

class _SyncSettingsPageState extends State<_SyncSettingsPage> {
  bool _busy = false;
  String? _status;

  Future<void> _showWebDavLoginDialog() async {
    final urlCtrl = TextEditingController(
      text: widget.controller.webDavUrl ?? '',
    );
    final userCtrl = TextEditingController(
      text: widget.controller.webDavUsername ?? '',
    );
    final passCtrl = TextEditingController();
    final folderCtrl = TextEditingController(
      text: widget.controller.webDavFolder,
    );

    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('WebDAV Login'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Server URL *',
                  hintText: 'https://cloud.example.com/remote.php/dav/files/user/',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: userCtrl,
                decoration: const InputDecoration(labelText: 'Username *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password / App Password *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: folderCtrl,
                decoration: const InputDecoration(
                  labelText: 'Remote Folder',
                  hintText: '/OrbitLeaf',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Connect'),
          ),
        ],
      ),
    );

    final url = urlCtrl.text.trim();
    final user = userCtrl.text.trim();
    final pass = passCtrl.text;
    final folder = folderCtrl.text.trim();
    urlCtrl.dispose();
    userCtrl.dispose();
    passCtrl.dispose();
    folderCtrl.dispose();

    if (submit != true || url.isEmpty || user.isEmpty || pass.isEmpty) return;

    setState(() {
      _busy = true;
      _status = 'Connecting to WebDAV...';
    });
    final res = await widget.controller.loginWebDav(
      url: url,
      username: user,
      password: pass,
      folder: folder,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = res.message;
    });
  }

  Future<void> _syncNow() async {
    setState(() {
      _busy = true;
      _status = 'Syncing with WebDAV...';
    });
    final res = await widget.controller.syncWebDavNow();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = res.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final c = context.pdfColors;
        final connected = widget.controller.isWebDavConnected;
        final lastSync = widget.controller.webDavLastSyncMillis;

        return Scaffold(
          backgroundColor: c.home,
          appBar: AppBar(
            backgroundColor: c.home,
            foregroundColor: c.text,
            elevation: 0,
            title: const Text(
              'Sync',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_busy) const LinearProgressIndicator(),
              if (_status != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _status!,
                    style: TextStyle(color: c.accent, fontSize: 13),
                  ),
                ),
              ],
              _GroupedMenuCard(
                items: [
                  _MenuItemData(
                    icon: Icons.cloud_done_outlined,
                    title: 'WebDAV',
                    subtitle: connected
                        ? 'Connected as ${widget.controller.webDavUsername}'
                            '${lastSync != null ? ' • Synced' : ''}'
                        : 'Tap to sign in with your WebDAV server',
                    onTap: _busy ? () {} : _showWebDavLoginDialog,
                  ),
                ],
              ),
              if (connected) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: c.accent,
                          foregroundColor: c.onAccent,
                        ),
                        onPressed: _busy ? null : _syncNow,
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('Sync Now'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              await widget.controller.disconnectWebDav();
                              if (!mounted) return;
                              setState(() => _status = 'WebDAV disconnected.');
                            },
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              _GroupedMenuCard(
                items: [
                  _MenuItemData(
                    icon: Icons.add_to_drive_outlined,
                    title: 'Google Drive',
                    subtitle: 'Requires OAuth & backend • Coming soon',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Google Drive sync requires OAuth backend (coming soon).',
                          ),
                        ),
                      );
                    },
                  ),
                  _MenuItemData(
                    icon: Icons.cloud_queue_outlined,
                    title: 'MEGA',
                    subtitle: 'Requires MEGA SDK & auth backend • Coming soon',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'MEGA sync requires MEGA auth backend (coming soon).',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModelsSettingsPage extends StatelessWidget {
  const _ModelsSettingsPage();

  void _notify(BuildContext context, String model) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$model model download coming soon.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdfColors;
    return Scaffold(
      backgroundColor: c.home,
      appBar: AppBar(
        backgroundColor: c.home,
        foregroundColor: c.text,
        elevation: 0,
        title: const Text(
          'Models',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'On-device models run locally for privacy. Downloadable model packs are coming soon.',
            style: TextStyle(color: c.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          _GroupedMenuCard(
            items: [
              _MenuItemData(
                icon: Icons.record_voice_over_outlined,
                title: 'Text to Voice',
                subtitle: 'Offline voice narration for PDFs & EPUBs • Coming soon',
                onTap: () => _notify(context, 'Text to Voice'),
              ),
              _MenuItemData(
                icon: Icons.auto_awesome_outlined,
                title: 'AI Assistant',
                subtitle: 'On-device summarize, Q&A & study notes • Coming soon',
                onTap: () => _notify(context, 'AI Assistant'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GroupedMenuCard(
            items: [
              _MenuItemData(
                icon: Icons.manage_search_outlined,
                title: 'Select & Search',
                subtitle: 'Instant lookup on selected text • Coming soon',
                onTap: () => _notify(context, 'Select & Search'),
              ),
              _MenuItemData(
                icon: Icons.translate_outlined,
                title: 'Translate',
                subtitle: 'Offline multi-language translation • Coming soon',
                onTap: () => _notify(context, 'Translate'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _GroupedMenuCard(
            items: [
              _MenuItemData(
                icon: Icons.document_scanner_outlined,
                title: 'OCR (Text Recognition)',
                subtitle: 'Extract text from scanned PDFs & images • Coming soon',
                onTap: () => _notify(context, 'OCR'),
              ),
              _MenuItemData(
                icon: Icons.hub_outlined,
                title: 'Library Search Index',
                subtitle: 'Local semantic search across documents • Coming soon',
                onTap: () => _notify(context, 'Library Search Index'),
              ),
              _MenuItemData(
                icon: Icons.menu_book_outlined,
                title: 'Offline Dictionary',
                subtitle: 'Word definitions while reading • Coming soon',
                onTap: () => _notify(context, 'Offline Dictionary'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
