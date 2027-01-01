import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:orbitleaf/models/document_models.dart';
import 'package:orbitleaf/state/app_controller.dart';
import 'package:orbitleaf/ui/app_root.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home tabs switch and open document into multi-tab viewer', (tester) async {
    final controller = AppController();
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
    final controller = AppController();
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
    final restored = AppController();
    await restored.openPath('/tmp/b.pdf');
    expect(restored.activeTab?.currentPage, 2);
  });

  testWidgets('Opens EPUB and XLSX documents in multi-tab UniversalReader', (tester) async {
    final controller = AppController();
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
}
