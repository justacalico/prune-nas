import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/api/demo_prune_api.dart';
import 'package:prune/app.dart';
import 'package:prune/prune_controller.dart';

import 'test_harness.dart';

void main() {
  setUpAll(() async {
    await loadTestFonts();
    goldenFileComparator = TolerantGoldenFileComparator(
      Uri.file('${Directory.current.path}/test/golden_test.dart'),
    );
  });

  const pages = [
    (0, 'dashboard'),
    (1, 'storage'),
    (2, 'folders'),
    (3, 'files'),
    (4, 'snapshots'),
    (5, 'backups'),
    (6, 'apps'),
    (7, 'vms'),
    (8, 'activity'),
    (9, 'health'),
    (10, 'settings'),
  ];

  for (final page in pages) {
    testWidgets('${page.$2} golden', (tester) async {
      await pumpPrune(
        tester,
        navIndex: page.$1,
        advanced: page.$1 == 1 || page.$1 == 2 || page.$1 == 3,
        size: const Size(1440, 1100),
      );
      await expectLater(
        find.byType(PruneRoot),
        matchesGoldenFile('goldens/${page.$2}.png'),
      );
      await finishSurfaceSize(tester);
    });
  }

  testWidgets('setup golden', (tester) async {
    await pumpPrune(
      tester,
      api: const DemoPruneApi(configured: false),
      size: const Size(1440, 1100),
    );
    await expectLater(
      find.byType(PruneRoot),
      matchesGoldenFile('goldens/setup.png'),
    );
    await finishSurfaceSize(tester);
  });

  testWidgets('login golden', (tester) async {
    await pumpPrune(
      tester,
      api: const DemoPruneApi(authenticated: false),
      size: const Size(1440, 1100),
    );
    await expectLater(
      find.byType(PruneRoot),
      matchesGoldenFile('goldens/login.png'),
    );
    await finishSurfaceSize(tester);
  });

  testWidgets('mobile golden', (tester) async {
    await pumpPrune(tester, size: const Size(430, 932));
    await expectLater(
      find.byType(PruneRoot),
      matchesGoldenFile('goldens/mobile.png'),
    );
    await finishSurfaceSize(tester);
  });

  testWidgets('light and localized golden', (tester) async {
    final controller = await pumpPrune(
      tester,
      navIndex: 10,
      locale: const Locale('zh'),
      size: const Size(1440, 1100),
    );
    await controller.setThemeChoice(PruneThemeChoice.light);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(PruneRoot),
      matchesGoldenFile('goldens/settings-light-zh.png'),
    );
    await finishSurfaceSize(tester);
  });
}

class TolerantGoldenFileComparator extends LocalFileComparator {
  TolerantGoldenFileComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= 0.01;
    if (passed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
