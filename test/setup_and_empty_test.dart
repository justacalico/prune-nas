import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/api/demo_prune_api.dart';

import 'test_harness.dart';

void main() {
  testWidgets('setup validates and reports a failed connection', (
    tester,
  ) async {
    await pumpPrune(tester, api: const EmptyPruneApi(configured: false));
    expect(find.text('Set up Prune'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(2), 'bad-password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(3), '123456');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapText(tester, 'Continue');
    expect(
      find.text('Could not connect. Check the address and credentials.'),
      findsOneWidget,
    );
    await finishSurfaceSize(tester);
  });

  testWidgets('setup accepts credentials and submits from the password field', (
    tester,
  ) async {
    await pumpPrune(tester, api: const DemoPruneApi(configured: false));
    await tester.enterText(find.byType(TextField).at(2), 'password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await finishSurfaceSize(tester);
  });

  testWidgets('login validates and reports failed credentials', (tester) async {
    await pumpPrune(tester, api: const DemoPruneApi(authenticated: false));
    expect(find.text('Sign in to Prune'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'bad');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), '000000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tapText(tester, 'Sign in');
    expect(find.text('Incorrect username, password or code.'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('login accepts credentials and submits from the otp field', (
    tester,
  ) async {
    await pumpPrune(tester, api: const DemoPruneApi(authenticated: false));
    await tester.enterText(find.byType(TextField).at(0), 'owner');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.enterText(find.byType(TextField).at(2), '123456');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to Prune'), findsNothing);
    await finishSurfaceSize(tester);
  });

  testWidgets('missing authentication state renders a loading indicator', (
    tester,
  ) async {
    await pumpPrune(tester, api: const AuthFailingPruneApi(), settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('empty server state renders every empty panel', (tester) async {
    final controller = await pumpPrune(tester, api: const EmptyPruneApi());
    final expected = <int, String>{
      2: 'No folders yet',
      4: 'No snapshots yet',
      5: 'No backup jobs yet',
      6: 'No apps installed',
      7: 'No virtual machines',
      8: 'No activity',
      9: 'No issues found',
    };
    for (final entry in expected.entries) {
      controller.selectNav(entry.key);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
    await finishSurfaceSize(tester);
  });

  testWidgets('failed loads render the no-data dashboard', (tester) async {
    final controller = await pumpPrune(tester, api: const FailingPruneApi());
    expect(controller.loadError, 'load-failed');
    expect(find.text('Nothing to show yet'), findsWidgets);
    await finishSurfaceSize(tester);
  });
}
