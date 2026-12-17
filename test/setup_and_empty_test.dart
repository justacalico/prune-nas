import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/api/demo_prune_api.dart';
import 'package:prune/api/models.dart';

import 'test_harness.dart';

class UntrustedCertificateApi extends DemoPruneApi {
  UntrustedCertificateApi() : super(configured: false);

  static const fingerprint =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
  int bootstrapCalls = 0;
  String trustedFingerprint = '';

  @override
  Future<CertificateProbe> probeCertificate(String serverAddress) async =>
      const CertificateProbe(fingerprint: fingerprint, requiresTrust: true);

  @override
  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
    String certificateFingerprint = '',
  ]) async {
    bootstrapCalls += 1;
    trustedFingerprint = certificateFingerprint;
    if (certificateFingerprint.isEmpty) {
      return const OperationResult(false, 'untrusted');
    }
    return const OperationResult(true, 'connected');
  }
}

class MissingHealthDataApi extends DemoPruneApi {
  const MissingHealthDataApi();

  @override
  Future<DashboardData> loadDashboard() async {
    final data = await super.loadDashboard();
    return DashboardData(
      status: data.status,
      cpu: data.cpu,
      memory: data.memory,
      pools: data.pools,
      disks: const [
        DiskInfo(
          name: 'vda',
          serial: '',
          pool: '',
          status: 'online',
          size: 1024,
          temperature: null,
          smartStatus: 'unknown',
        ),
      ],
      shares: data.shares,
      apps: data.apps,
      vms: data.vms,
      snapshots: data.snapshots,
      replications: data.replications,
      activity: data.activity,
      health: const HealthInfo(
        cpuModel: 'CPU',
        cpuCores: 1,
        cpuPercent: 0,
        memoryPercent: 0,
        memoryText: '',
        networkText: '',
        upsStatus: 'not_configured',
        upsDetail: '',
        advisories: [],
      ),
    );
  }
}

class ThrowingProbeApi extends DemoPruneApi {
  const ThrowingProbeApi() : super(configured: false);

  @override
  Future<CertificateProbe> probeCertificate(String serverAddress) async =>
      throw StateError('offline');
}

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
      find.text(
        'Could not connect. Check the address and credentials. You may need to use https:// in the server address.',
      ),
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

  testWidgets('setup asks before trusting a self signed certificate', (
    tester,
  ) async {
    final api = UntrustedCertificateApi();
    await pumpPrune(tester, api: api);
    await tapText(tester, 'Continue');
    expect(find.text('Check the TrueNAS certificate'), findsOneWidget);
    expect(api.bootstrapCalls, 0);
    await tester.enterText(find.byType(TextField).at(0), 'https://other.local');
    await tester.pumpAndSettle();
    expect(find.text('Check the TrueNAS certificate'), findsNothing);
    await tapText(tester, 'Continue');
    expect(find.text('Check the TrueNAS certificate'), findsOneWidget);
    final continueButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Continue'),
    );
    expect(continueButton.onPressed, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tapText(tester, 'Continue');
    expect(api.bootstrapCalls, 1);
    expect(api.trustedFingerprint, UntrustedCertificateApi.fingerprint);
    await finishSurfaceSize(tester);
  });

  testWidgets('setup reports a certificate probe failure', (tester) async {
    await pumpPrune(tester, api: const ThrowingProbeApi());
    await tapText(tester, 'Continue');
    expect(
      find.text(
        'Could not connect. Check the address and credentials. You may need to use https:// in the server address.',
      ),
      findsOneWidget,
    );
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

  testWidgets('missing UPS and temperature data render honest empty states', (
    tester,
  ) async {
    final controller = await pumpPrune(
      tester,
      api: const MissingHealthDataApi(),
    );
    controller.selectNav(9);
    await tester.pumpAndSettle();
    expect(find.text('No UPS configured'), findsWidgets);
    expect(
      find.text('Connect a UPS in TrueNAS to monitor power events.'),
      findsOneWidget,
    );
    expect(find.text('Unknown'), findsOneWidget);
    await finishSurfaceSize(tester);
  });

  testWidgets('failed loads render the no-data dashboard', (tester) async {
    final controller = await pumpPrune(tester, api: const FailingPruneApi());
    expect(controller.loadError, 'load-failed');
    expect(find.text('Nothing to show yet'), findsWidgets);
    await finishSurfaceSize(tester);
  });
}
