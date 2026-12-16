import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_harness.dart';

void main() {
  testWidgets('dashboard uses stacked cards on narrow screens', (tester) async {
    await pumpPrune(tester, size: const Size(500, 2000));
    expect(find.text('Total storage'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('file refresh shows the loading state', (tester) async {
    await pumpPrune(tester, navIndex: 3, api: SlowFilesPruneApi());
    await tester.tap(find.byIcon(Icons.refresh).first);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump();
    await finishSurfaceSize(tester);
  });

  testWidgets('failed update checks render the failure state', (tester) async {
    final controller = await pumpPrune(
      tester,
      navIndex: 10,
      api: const EmptyPruneApi(),
    );
    await controller.checkUpdates();
    await tester.pumpAndSettle();
    expect(controller.updateState?.failed, isTrue);
    expect(find.text('The update check failed.'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('logout returns to the sign-in screen', (tester) async {
    final controller = await pumpPrune(tester);
    await controller.logout();
    await tester.pumpAndSettle();
    expect(controller.authState?.authenticated, isFalse);
    expect(controller.dashboard, isNull);
    expect(find.text('Sign in to Prune'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('up-to-date update checks render the current version', (
    tester,
  ) async {
    final controller = await pumpPrune(
      tester,
      navIndex: 10,
      api: const UpToDatePruneApi(),
    );
    await controller.checkUpdates();
    await tester.pumpAndSettle();
    expect(find.text('Up to date · 0.1.0'), findsOneWidget);
    await finishSurfaceSize(tester);
  });
}
