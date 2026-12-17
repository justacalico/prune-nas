import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/widgets/app_icon.dart';

void main() {
  test('icon urls are classified by path', () {
    expect(
      iconIsSvg('https://cdn.example/apps/jellyfin/icons/icon.svg'),
      isTrue,
    );
    expect(iconIsSvg('https://cdn.example/icon.svg?cache=1'), isTrue);
    expect(
      iconIsSvg('https://cdn.example/apps/radarr/icons/icon.png'),
      isFalse,
    );
    expect(iconIsSvg('not a url'), isFalse);
  });

  testWidgets('missing and failed icons use the name letter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            AppIcon(url: '', name: 'radarr'),
            AppIcon(url: '', name: '  '),
            AppIcon(url: 'https://127.0.0.1:9/missing.png', name: 'radarr'),
            AppIcon(url: 'https://127.0.0.1:9/missing.svg', name: 'jellyfin'),
          ],
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('R'), findsWidgets);
    expect(find.text('?'), findsOneWidget);
    expect(find.text('J'), findsWidgets);
  });
}
