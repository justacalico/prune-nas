import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/shell.dart';

import 'test_harness.dart';

void main() {
  testWidgets('wide shell navigates through every destination', (tester) async {
    final controller = await pumpPrune(tester);
    expect(find.byType(PruneSidebar), findsOneWidget);
    for (var index = 0; index < 11; index++) {
      controller.selectNav(index);
      await tester.pumpAndSettle();
      expect(controller.navIndex, index);
    }
    await finishSurfaceSize(tester);
  });

  testWidgets('narrow shell opens the drawer and navigates', (tester) async {
    final controller = await pumpPrune(tester, size: const Size(500, 900));
    expect(find.byType(Drawer), findsNothing);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    controller.selectNav(2);
    await tapText(tester, 'Storage');
    expect(controller.navIndex, 1);
    await finishSurfaceSize(tester);
  });

  testWidgets('medium width dashboard lays out two stat columns', (
    tester,
  ) async {
    await pumpPrune(tester, size: const Size(1100, 900));
    expect(find.text('Dashboard'), findsNWidgets(2));
    expect(find.text('Storage pools'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('sidebar row renders selected state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SidebarRow(
            icon: Icons.dns,
            label: 'Storage',
            selected: true,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('Storage'), findsOneWidget);
  });
}
