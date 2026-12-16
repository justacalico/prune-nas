import 'package:flutter_test/flutter_test.dart';
import 'package:prune/app.dart';
import 'package:prune/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('application entrypoint starts the root widget', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(app.main);
    await tester.pump();
    expect(find.byType(PruneRoot), findsOneWidget);
  });
}
