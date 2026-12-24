import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pdfcraft_flutter/models/document_models.dart';
import 'package:pdfcraft_flutter/state/app_controller.dart';
import 'package:pdfcraft_flutter/ui/app_root.dart';

void main() {
  testWidgets('Home tabs switch and open document into multi-tab viewer', (tester) async {
    final controller = AppController();
    await tester.pumpWidget(AppRoot(controller: controller));

    expect(find.text('No open documents'), findsOneWidget);

    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    expect(find.text('Compress PDF'), findsOneWidget);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1 of 3'), findsOneWidget);
    expect(controller.tabs.length, 1);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text('Page 2 of 3'), findsOneWidget);
    expect(controller.activeTab?.progressFraction, closeTo(2 / 3, 0.01));
  });

  test('AppController deduplicates already open path and closes tabs cleanly', () async {
    final controller = AppController();
    await controller.openPath('/tmp/a.pdf');
    await controller.openPath('/tmp/b.pdf');
    expect(controller.tabs.length, 2);

    await controller.openPath('/tmp/a.pdf');
    expect(controller.tabs.length, 2);
    expect(controller.activeTabIndex, 0);

    await controller.closeTab(0);
    expect(controller.tabs.length, 1);
    expect(controller.activeTab?.document.name, 'b.pdf');
    expect(HomeTab.values.length, 4);
  });
}
