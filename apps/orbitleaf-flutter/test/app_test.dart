import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:orbitleaf/bridge/engine_bridge.dart';
import 'package:orbitleaf/models/document_models.dart';
import 'package:orbitleaf/services/rss_feed_service.dart';
import 'package:orbitleaf/state/app_controller.dart';
import 'package:orbitleaf/ui/app_root.dart';

class _TestEngineBridge implements EngineBridge {
  int _nextId = 1;

  @override
  Future<String> engineVersion() async => '0.18.1-test';

  @override
  Future<DocumentInfo> openPath(String path, {String? password}) async {
    final name =
        path.split('/').last.isEmpty ? 'document.pdf' : path.split('/').last;
    return DocumentInfo(
      id: _nextId++,
      name: name,
      path: path,
      hasOutline: true,
      pages: const [
        PageInfo(width: 595, height: 842, label: '1'),
        PageInfo(width: 595, height: 842, label: '2'),
        PageInfo(width: 595, height: 842, label: '3'),
      ],
    );
  }

  @override
  Future<DocumentInfo> openBytes(
    String name,
    Uint8List bytes, {
    String? password,
  }) async {
    return DocumentInfo(
      id: _nextId++,
      name: name,
      pages: const [PageInfo(width: 595, height: 842, label: '1')],
      fileSize: bytes.length,
    );
  }

  @override
  Future<void> close(int docId) async {}

  @override
  Future<List<OutlineEntry>> outline(int docId) async => const [
        OutlineEntry(title: 'Cover', level: 0, page: 0, children: 0),
        OutlineEntry(title: 'Chapter 1', level: 0, page: 1, children: 1),
        OutlineEntry(title: 'Section 1.1', level: 1, page: 2, children: 0),
      ];

  @override
  Future<RenderedImage> renderPage(
    int docId,
    int page, {
    double scale = 1.0,
    bool preview = false,
  }) async {
    const w = 16;
    const h = 16;
    return RenderedImage(
      width: w,
      height: h,
      rgba: Uint8List.fromList(List.filled(w * h * 4, 255)),
    );
  }

  @override
  Future<UniversalDocument> readUniversal(String path) async {
    final name = path.split('/').last;
    final fmt = DocumentFormat.fromPath(path);
    if (fmt == DocumentFormat.spreadsheet) {
      return UniversalDocument(
        title: name,
        format: fmt.badge,
        sheets: const [
          UniversalSheet(
            name: 'Sheet 1',
            rows: [
              ['Item', 'Status', 'Value'],
              ['OrbitLeaf', 'Ready', '100%'],
            ],
          ),
        ],
      );
    }
    return UniversalDocument(
      title: name,
      format: fmt.badge,
      chapters: [
        UniversalChapter(
          title: '$name — Section 1',
          text: 'Opened $name in OrbitLeaf universal reader.',
        ),
      ],
    );
  }

  @override
  Future<String> execute(String tool, String argsJson) async => '{}';
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home tabs switch and open document into multi-tab viewer', (tester) async {
    final controller = AppController(bridge: _TestEngineBridge());
    await tester.pumpWidget(AppRoot(controller: controller));

    expect(find.text('No open documents'), findsOneWidget);

    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(find.text('Compress PDF'), findsOneWidget);

    await tester.runAsync(() => controller.openPath('/sample/document.pdf'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Page 1 of 3 • 33%'), findsOneWidget);
    expect(controller.tabs.length, 1);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Page 2 of 3 • 67%'), findsOneWidget);
    expect(controller.activeTab?.progressFraction, closeTo(2 / 3, 0.01));

    await tester.tap(find.byTooltip('Night reading mode'));
    await tester.pump();
    expect(controller.nightMode, isTrue);

    await tester.tap(find.byTooltip('Annotate & edit'));
    await tester.pump();
    expect(find.text('Note'), findsOneWidget);
    expect(find.text('Rotate'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });

  test('AppController persists reading progress and deduplicates open tabs', () async {
    final controller = AppController(bridge: _TestEngineBridge());
    await controller.openPath('/tmp/a.pdf');
    await controller.openPath('/tmp/b.pdf');
    expect(controller.tabs.length, 2);

    controller.updateProgress(page: 2);
    expect(controller.activeTab?.currentPage, 2);

    await controller.openPath('/tmp/a.pdf');
    expect(controller.tabs.length, 2);
    expect(controller.activeTabIndex, 0);

    await controller.closeTab(0);
    expect(controller.tabs.length, 1);
    expect(controller.activeTab?.document.name, 'b.pdf');
    expect(HomeTab.values.length, 4);

    // Reopening /tmp/b.pdf in a fresh controller restores page 2 progress.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final restored = AppController(bridge: _TestEngineBridge());
    await restored.openPath('/tmp/b.pdf');
    expect(restored.activeTab?.currentPage, 2);
  });

  testWidgets('Opens EPUB and XLSX documents in multi-tab UniversalReader', (tester) async {
    final controller = AppController(bridge: _TestEngineBridge());
    await tester.pumpWidget(AppRoot(controller: controller));

    await tester.runAsync(() => controller.openPath('/books/novel.epub'));
    await tester.pump();
    expect(controller.activeTab?.document.format, DocumentFormat.epub);
    expect(find.textContaining('novel.epub — Section 1'), findsOneWidget);

    await tester.runAsync(() => controller.openPath('/sheets/budget.xlsx'));
    await tester.pump();
    expect(controller.tabs.length, 2);
    expect(controller.activeTab?.document.format, DocumentFormat.spreadsheet);
    expect(find.text('OrbitLeaf'), findsOneWidget);
  });

  test('Feed sources are off by default and custom links auto-categorize', () {
    final controller = AppController(bridge: _TestEngineBridge());
    expect(controller.feedSources, isNotEmpty);
    expect(controller.enabledFeedSources, isEmpty);

    controller.addCustomFeed(url: 'https://example.com/manga/one');
    controller.addCustomFeed(url: 'https://example.com/paper.pdf');
    controller.addCustomFeed(
      url: 'https://example.com/feed.xml',
      category: FeedCategory.novel,
    );

    final enabled = controller.enabledFeedSources;
    expect(enabled.length, 3);
    expect(enabled[0].category, FeedCategory.manga);
    expect(enabled[1].category, FeedCategory.pdf);
    expect(enabled[2].category, FeedCategory.novel);
  });

  test('RssFeedService parses RSS 2.0 items with image and summary', () {
    const src = FeedSource(
      id: 'test',
      name: 'Test Feed',
      author: 'Tester',
      url: 'https://example.com/rss',
      siteUrl: 'https://example.com',
      license: 'MIT',
      category: FeedCategory.feed,
      enabled: true,
    );
    const xml = '''
<rss version="2.0">
  <channel>
    <item>
      <title>OrbitLeaf 1.0</title>
      <link>https://example.com/post-1</link>
      <description><![CDATA[<img src="https://example.com/pic.jpg"/><p>Hello <b>world</b></p>]]></description>
    </item>
  </channel>
</rss>''';
    final items = RssFeedService.parseFeedXml(xml, src);
    expect(items.length, 1);
    expect(items.first.title, 'OrbitLeaf 1.0');
    expect(items.first.link, 'https://example.com/post-1');
    expect(items.first.imageUrl, 'https://example.com/pic.jpg');
    expect(items.first.summary, 'Hello world');
  });
}
