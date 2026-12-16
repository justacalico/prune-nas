import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/api/demo_prune_api.dart';
import 'package:prune/api/models.dart';
import 'package:prune/prune_controller.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'test_harness.dart';

Future<void> saveDialog(WidgetTester tester, List<String> values) async {
  final fields = find.byType(TextField);
  for (var index = 0; index < values.length; index++) {
    await tester.enterText(fields.at(index), values[index]);
  }
  await tapText(tester, 'Save');
}

class MissingSerialApi extends DemoPruneApi {
  const MissingSerialApi();

  @override
  Future<DashboardData> loadDashboard() async {
    final data = DemoPruneApi.dashboard();
    return DashboardData(
      status: data.status,
      cpu: data.cpu,
      memory: data.memory,
      pools: data.pools,
      disks: const [
        DiskInfo(
          name: 'vdb',
          serial: '',
          pool: '',
          status: 'online',
          size: 1000000000,
          temperature: 0,
          smartStatus: 'unknown',
        ),
      ],
      shares: data.shares,
      apps: data.apps,
      vms: data.vms,
      snapshots: data.snapshots,
      replications: data.replications,
      activity: data.activity,
      health: data.health,
    );
  }
}

class CertificateStatusApi extends DemoPruneApi {
  const CertificateStatusApi();

  @override
  Future<DashboardData> loadDashboard() async => DemoPruneApi.dashboard(
    certificateFingerprint:
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
  );
}

void main() {
  late FakeUrlLauncher launcher;

  setUp(() {
    launcher = FakeUrlLauncher();
    UrlLauncherPlatform.instance = launcher;
  });

  testWidgets('dashboard links to activity', (tester) async {
    final controller = await pumpPrune(tester);
    await tapText(tester, 'View');
    expect(controller.navIndex, 8);
    await finishSurfaceSize(tester);
  });

  testWidgets('app actions and install dialog run', (tester) async {
    await pumpPrune(tester, navIndex: 6, api: const DemoPruneApi());
    await tapText(tester, 'Install app');
    await saveDialog(tester, ['jellyfin', 'tank']);
    expect(find.text('jellyfin'), findsNothing);
    await tapText(tester, 'Open web UI');
    expect(launcher.urls, contains('http://nas.home:8096'));
    await tapText(tester, 'Stop');
    await tapText(tester, 'Update app');
    await finishSurfaceSize(tester);
  });

  testWidgets('folder creation, user creation and share actions run', (
    tester,
  ) async {
    final controller = await pumpPrune(tester, navIndex: 2, advanced: true);
    await tapText(tester, 'New user');
    await saveDialog(tester, ['calico', 'secret']);
    await tapText(tester, 'New folder');
    await saveDialog(tester, ['Media', 'tank', '1 TiB']);
    await tapText(tester, 'Browse');
    expect(controller.navIndex, 3);
    expect(controller.currentPath, '/mnt/tank/media');
    await finishSurfaceSize(tester);
  });

  testWidgets('file browser actions, dialog and directory navigation run', (
    tester,
  ) async {
    final controller = await pumpPrune(tester, navIndex: 3, advanced: true);
    expect(find.text('Movies'), findsOneWidget);
    await tapText(tester, 'Upload file');
    await tapText(tester, 'Download from URL');
    await saveDialog(tester, [
      'https://example.com/file.iso',
      '/mnt/tank/media',
    ]);
    await tapText(tester, 'New folder');
    await saveDialog(tester, ['Photos']);
    await tapText(tester, 'Movies');
    expect(controller.currentPath, '/mnt/tank/media/Movies');
    await tapIcon(tester, Icons.download_outlined);
    await finishSurfaceSize(tester);
  });

  testWidgets('snapshot creation and actions run', (tester) async {
    await pumpPrune(tester, navIndex: 4);
    await tapText(tester, 'Create snapshot');
    await saveDialog(tester, ['tank/media', 'manual-test']);
    await tapIcon(tester, Icons.restore);
    await tapText(tester, 'Continue');
    await tapIcon(tester, Icons.delete_outline);
    await tapText(tester, 'Continue');
    await finishSurfaceSize(tester);
  });

  testWidgets('replication creation and actions run', (tester) async {
    await pumpPrune(tester, navIndex: 5);
    await tapText(tester, 'New replication');
    await saveDialog(tester, ['offsite', 'tank/backups', 'remote/backups']);
    await tapText(tester, 'Start');
    await finishSurfaceSize(tester);
  });

  testWidgets('storage creation and pool actions run', (tester) async {
    await pumpPrune(tester, navIndex: 1, advanced: true);
    await tapText(tester, 'Create pool');
    await saveDialog(tester, ['tank', 'raidz2', 'vdb vdc vdd']);
    await tapText(tester, 'Continue');
    await tapText(tester, 'Scrub now');
    await finishSurfaceSize(tester);
  });

  testWidgets('pool creation warns and can cancel duplicate serial disks', (
    tester,
  ) async {
    await pumpPrune(tester, api: const MissingSerialApi(), navIndex: 1);
    await tapText(tester, 'Create pool');
    await saveDialog(tester, ['testpool', 'stripe', 'vdb']);
    expect(
      find.textContaining('duplicate or missing serial numbers'),
      findsOneWidget,
    );
    await tapText(tester, 'Cancel');
    await finishSurfaceSize(tester);
  });

  testWidgets('vm creation and lifecycle actions run', (tester) async {
    await pumpPrune(tester, navIndex: 7);
    await tapText(tester, 'Create VM');
    await saveDialog(tester, ['test', 'Linux', '4096', '2']);
    await tapText(tester, 'Stop');
    await tapText(tester, 'Restart');
    await tapText(tester, 'Clone');
    await tapText(tester, 'Delete');
    await tapText(tester, 'Continue');
    await finishSurfaceSize(tester);
  });

  testWidgets('activity dismiss action runs', (tester) async {
    await pumpPrune(tester, navIndex: 8);
    await tapText(tester, 'Dismiss');
    await finishSurfaceSize(tester);
  });

  testWidgets('operation dialog can be cancelled', (tester) async {
    await pumpPrune(tester, navIndex: 6);
    await tapText(tester, 'Install app');
    await tapText(tester, 'Cancel');
    expect(find.text('Install app'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('settings preferences and update flow run', (tester) async {
    final controller = await pumpPrune(
      tester,
      navIndex: 10,
      api: const SlowPruneApi(),
    );
    expect(find.text('Updates have not been checked yet.'), findsOneWidget);
    await tapText(tester, 'Light');
    expect(controller.themeChoice, PruneThemeChoice.light);
    await tapText(tester, 'Dark');
    await tapText(tester, 'OLED');
    await tapText(tester, 'System');
    await tapText(tester, 'System default');
    await tapText(tester, 'Traditional English');
    await tapText(tester, '简体中文');
    await tapText(tester, 'Русский');
    await tapText(tester, 'Gaeilge');
    await controller.setLocale(null);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(controller.advancedMode, isTrue);
    final osUpdateButton = find.widgetWithText(OutlinedButton, 'Check now');
    await tester.ensureVisible(osUpdateButton.first);
    await tester.pumpAndSettle();
    await tester.tap(osUpdateButton.first);
    await tester.pumpAndSettle();
    final updateButton = find.widgetWithText(FilledButton, 'Check now');
    await tester.ensureVisible(updateButton.first);
    await tester.pumpAndSettle();
    await tester.tap(updateButton.first);
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.pumpAndSettle();
    expect(controller.updateState?.updateAvailable, isTrue);
    await tapText(tester, 'View release');
    await tapText(tester, 'All releases');
    expect(
      launcher.urls,
      contains('https://gitlab.com/HttpAnimations/prune-nas/-/releases/v0.2.0'),
    );
    expect(
      launcher.urls,
      contains('https://gitlab.com/HttpAnimations/prune-nas/-/releases'),
    );
    await finishSurfaceSize(tester);
  });

  testWidgets('settings shows the pinned certificate fingerprint', (
    tester,
  ) async {
    await pumpPrune(tester, api: const CertificateStatusApi(), navIndex: 10);
    expect(find.text('Certificate fingerprint'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('settings server, notification and security actions run', (
    tester,
  ) async {
    await pumpPrune(tester, navIndex: 10);
    final configureButtons = find.text('Configure');
    await tester.ensureVisible(find.text('Email notifications').first);
    await tester.pumpAndSettle();
    await tester.tap(configureButtons.first);
    await tester.pumpAndSettle();
    await saveDialog(tester, ['owner@example.com']);
    await tester.tap(configureButtons.at(1));
    await tester.pumpAndSettle();
    await saveDialog(tester, ['https://example.com/hook']);
    await tester.tap(find.text('Test').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test').at(1));
    await tester.pumpAndSettle();
    await tester.tap(configureButtons.at(2));
    await tester.pumpAndSettle();
    await saveDialog(tester, ['old-password', 'new-password']);
    await tester.tap(configureButtons.last);
    await tester.pumpAndSettle();
    expect(find.text('Set up two-factor sign-in'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(find.text('Set up two-factor sign-in'), findsNothing);
    await tester.tap(configureButtons.last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Disable MFA'), findsWidgets);
    await tapText(tester, 'Disable MFA');
    expect(find.text('Disable MFA'), findsNothing);
    await tester.tap(configureButtons.last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Enable'));
    await tester.pumpAndSettle();
    expect(find.text('Disable MFA'), findsWidgets);
    await tapText(tester, 'Disable MFA');
    expect(find.text('Disable MFA'), findsNothing);
    final signOut = find.widgetWithText(OutlinedButton, 'Sign out').last;
    await tester.ensureVisible(signOut);
    await tester.pumpAndSettle();
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(find.text('Sign in to Prune'), findsOneWidget);
    await finishSurfaceSize(tester);
  });
}
