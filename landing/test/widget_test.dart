import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune_landing/landing_controller.dart';
import 'package:prune_landing/landing_page.dart';
import 'package:prune_landing/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('landing page renders', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = LandingController();
    await controller.load();
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(PruneLandingApp(controller: controller));
    await tester.pump();
    expect(find.byType(ShowcaseVisual), findsOneWidget);
    expect(find.byType(FeatureGrid), findsOneWidget);
  });
}
