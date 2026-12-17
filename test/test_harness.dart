import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/api/demo_prune_api.dart';
import 'package:prune/api/models.dart';
import 'package:prune/api/prune_api.dart';
import 'package:prune/app.dart';
import 'package:prune/prune_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class EmptyPruneApi implements PruneApi {
  final bool configured;

  const EmptyPruneApi({this.configured = true});

  static const emptyHealth = HealthInfo(
    cpuModel: '',
    cpuCores: 0,
    cpuPercent: 0,
    memoryPercent: 0,
    memoryText: '',
    networkText: '',
    upsStatus: '',
    upsDetail: '',
    advisories: [],
  );

  @override
  Future<DashboardData> loadDashboard() async => DashboardData(
    status: ServerStatus(
      configured: configured,
      connected: false,
      hostname: '',
      trueNasVersion: '',
      pruneVersion: '0.1.0',
      serverAddress: '',
    ),
    cpu: const Metric(
      label: 'CPU',
      value: 0,
      maximum: 0,
      displayValue: '',
      color: Color(0xFF5B8DEF),
    ),
    memory: const Metric(
      label: 'Memory',
      value: 0,
      maximum: 0,
      displayValue: '',
      color: Color(0xFF8B5CF6),
    ),
    pools: const [],
    disks: const [],
    shares: const [],
    apps: const [],
    vms: const [],
    snapshots: const [],
    replications: const [],
    activity: const [],
    health: emptyHealth,
  );

  @override
  Future<List<FileEntry>> listFiles(String path) async => const [];

  @override
  Future<AuthState> loadAuthState() async => AuthState(
    configured: configured,
    authenticated: configured,
    username: 'owner',
    mfaEnabled: false,
  );

  @override
  Future<OperationResult> login(
    String username,
    String password, [
    String otpToken = '',
  ]) async => const OperationResult(false, 'failed');

  @override
  Future<void> logout() async {}

  @override
  Future<OperationResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async => const OperationResult(false, 'failed');

  @override
  Future<MfaSetup?> startMfa() async => null;

  @override
  Future<OperationResult> enableMfa(String token) async =>
      const OperationResult(false, 'failed');

  @override
  Future<OperationResult> disableMfa() async =>
      const OperationResult(false, 'failed');

  @override
  Future<CertificateProbe> probeCertificate(String serverAddress) async =>
      const CertificateProbe(fingerprint: '', requiresTrust: false);

  @override
  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
    String certificateFingerprint = '',
  ]) async => const OperationResult(false, 'failed');

  @override
  Future<OperationResult> runAction(
    String target,
    String action,
    Map<String, String> values,
  ) async => const OperationResult(true, 'started');

  @override
  Future<OperationResult> uploadFile(
    String path,
    String filename,
    List<int> bytes,
  ) async => const OperationResult(true, 'uploaded');

  @override
  Future<NotificationSettings> loadNotificationSettings() async =>
      const NotificationSettings(emailRecipient: '', webhookUrl: '');

  @override
  Future<OperationResult> saveNotificationSettings(
    String emailRecipient,
    String webhookUrl,
  ) async => const OperationResult(true, 'saved');

  @override
  Future<OperationResult> testNotification(String kind) async =>
      const OperationResult(true, 'sent');

  @override
  Future<UpdateState> checkUpdates() async => throw StateError('offline');
}

class AuthFailingPruneApi extends DemoPruneApi {
  const AuthFailingPruneApi();

  @override
  Future<AuthState> loadAuthState() async => throw StateError('offline');
}

class SlowFilesPruneApi extends DemoPruneApi {
  var calls = 0;

  @override
  Future<List<FileEntry>> listFiles(String path) async {
    calls += 1;
    if (calls > 1) await Future<void>.delayed(const Duration(milliseconds: 80));
    return super.listFiles(path);
  }
}

class UpToDatePruneApi extends DemoPruneApi {
  const UpToDatePruneApi();

  @override
  Future<UpdateState> checkUpdates() async => const UpdateState(
    checking: false,
    failed: false,
    updateAvailable: false,
    currentVersion: '0.1.0',
    latestVersion: '0.1.0',
    releaseUrl: '',
    releasesUrl: '',
  );
}

class FailingPruneApi extends DemoPruneApi {
  const FailingPruneApi();

  @override
  Future<DashboardData> loadDashboard() async => throw StateError('offline');

  @override
  Future<NotificationSettings> loadNotificationSettings() async =>
      const NotificationSettings(emailRecipient: '', webhookUrl: '');

  @override
  Future<OperationResult> saveNotificationSettings(
    String emailRecipient,
    String webhookUrl,
  ) async => const OperationResult(true, 'saved');

  @override
  Future<OperationResult> testNotification(String kind) async =>
      const OperationResult(true, 'sent');

  @override
  Future<UpdateState> checkUpdates() async => throw StateError('offline');
}

class SlowPruneApi extends DemoPruneApi {
  const SlowPruneApi();

  @override
  Future<UpdateState> checkUpdates() async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return super.checkUpdates();
  }
}

class FakeUrlLauncher extends UrlLauncherPlatform {
  final urls = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    urls.add(url);
    return true;
  }
}

Future<void> loadTestFonts() async {
  final loader = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Inter-Medium.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
  await loader.load();
  final cjk = FontLoader('Noto Sans SC')
    ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Bold.ttf'));
  await cjk.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('assets/fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

Future<PruneController> pumpPrune(
  WidgetTester tester, {
  PruneApi api = const DemoPruneApi(),
  int navIndex = 0,
  bool advanced = false,
  Locale? locale,
  Size size = const Size(1440, 1100),
  Map<String, Object> preferences = const {},
  bool settle = true,
}) async {
  SharedPreferences.setMockInitialValues({
    'advanced': advanced,
    if (locale != null) 'language': locale.toLanguageTag(),
    ...preferences,
  });
  await tester.binding.setSurfaceSize(size);
  final controller = PruneController(api);
  await tester.pumpWidget(PruneRoot(api: api, controller: controller));
  await controller.initialize();
  if (advanced) await controller.setAdvancedMode(true);
  if (locale != null) await controller.setLocale(locale);
  controller.selectNav(navIndex);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return controller;
}

Future<void> finishSurfaceSize(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(null);
}

Future<void> tapText(
  WidgetTester tester,
  String text, {
  bool settle = true,
}) async {
  await tester.tap(find.text(text).first);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

Future<void> tapIcon(
  WidgetTester tester,
  IconData icon, {
  bool first = true,
}) async {
  final matches = find.byIcon(icon);
  await tester.tap(first ? matches.first : matches.last);
  await tester.pumpAndSettle();
}
