import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api/models.dart';
import 'api/prune_api.dart';

enum PruneThemeChoice { system, light, dark, oled }

class PickedUpload {
  final String name;
  final List<int> bytes;

  const PickedUpload(this.name, this.bytes);
}

Future<PickedUpload?> chooseUploadFile() async {
  try {
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return PickedUpload(file.name, await file.readAsBytes());
  } catch (_) {
    return null;
  }
}

class PruneController extends ChangeNotifier {
  final PruneApi api;
  final Future<PickedUpload?> Function() pickUploadFile;
  AuthState? authState;
  DashboardData? dashboard;
  List<FileEntry> files = const [];
  String currentPath = '/mnt/tank/media';
  bool loading = false;
  bool filesLoading = false;
  String loadError = '';
  int navIndex = 0;
  Locale? locale;
  PruneThemeChoice themeChoice = PruneThemeChoice.system;
  bool advancedMode = false;
  NotificationSettings notificationSettings = const NotificationSettings(
    emailRecipient: '',
    webhookUrl: '',
  );
  UpdateState? updateState;
  bool updateChecking = false;

  PruneController(this.api, {Future<PickedUpload?> Function()? uploadPicker})
    : pickUploadFile = uploadPicker ?? chooseUploadFile;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final language = prefs.getString('language') ?? '';
    if (language.isEmpty) {
      locale = null;
    } else {
      final parts = language.split('-');
      locale = Locale(parts.first, parts.length > 1 ? parts[1] : null);
    }
    themeChoice = PruneThemeChoice.values[prefs.getInt('theme') ?? 0];
    advancedMode = prefs.getBool('advanced') ?? false;
    notifyListeners();
    try {
      authState = await api.loadAuthState();
    } catch (_) {
      authState = null;
    }
    if (authState?.configured == true && authState?.authenticated == true) {
      await refresh();
    } else {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    loading = true;
    loadError = '';
    notifyListeners();
    try {
      dashboard = await api.loadDashboard();
      files = await api.listFiles(currentPath);
    } catch (_) {
      loadError = 'load-failed';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refreshFiles([String? path]) async {
    if (path != null) currentPath = path;
    filesLoading = true;
    notifyListeners();
    files = await api.listFiles(currentPath);
    filesLoading = false;
    notifyListeners();
  }

  void selectNav(int index) {
    navIndex = index;
    notifyListeners();
  }

  Future<void> setLocale(Locale? next) async {
    locale = next;
    final prefs = await SharedPreferences.getInstance();
    if (next == null) {
      await prefs.remove('language');
    } else {
      await prefs.setString('language', next.toLanguageTag());
    }
    notifyListeners();
  }

  Future<void> setThemeChoice(PruneThemeChoice next) async {
    themeChoice = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme', next.index);
    notifyListeners();
  }

  Future<void> setAdvancedMode(bool next) async {
    advancedMode = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('advanced', next);
    notifyListeners();
  }

  ThemeMode get themeMode {
    if (themeChoice == PruneThemeChoice.light) return ThemeMode.light;
    if (themeChoice == PruneThemeChoice.dark ||
        themeChoice == PruneThemeChoice.oled) {
      return ThemeMode.dark;
    }
    return ThemeMode.system;
  }

  Future<OperationResult> login(
    String username,
    String password, [
    String otpToken = '',
  ]) async {
    final result = await api.login(username, password, otpToken);
    if (result.ok) {
      authState = AuthState(
        configured: true,
        authenticated: true,
        username: username,
        mfaEnabled: authState?.mfaEnabled ?? false,
      );
      await refresh();
    }
    return result;
  }

  Future<void> logout() async {
    await api.logout();
    authState = AuthState(
      configured: authState?.configured ?? true,
      authenticated: false,
      username: '',
      mfaEnabled: authState?.mfaEnabled ?? false,
    );
    dashboard = null;
    notifyListeners();
  }

  Future<OperationResult> changePassword(
    String currentPassword,
    String newPassword,
  ) => api.changePassword(currentPassword, newPassword);

  Future<MfaSetup?> startMfa() => api.startMfa();

  Future<OperationResult> enableMfa(String token) async {
    final result = await api.enableMfa(token);
    if (result.ok) {
      final auth = authState;
      if (auth != null) {
        authState = AuthState(
          configured: auth.configured,
          authenticated: auth.authenticated,
          username: auth.username,
          mfaEnabled: true,
        );
        notifyListeners();
      }
    }
    return result;
  }

  Future<OperationResult> disableMfa() async {
    final result = await api.disableMfa();
    if (result.ok) {
      final auth = authState;
      if (auth != null) {
        authState = AuthState(
          configured: auth.configured,
          authenticated: auth.authenticated,
          username: auth.username,
          mfaEnabled: false,
        );
        notifyListeners();
      }
    }
    return result;
  }

  Future<CertificateProbe> probeCertificate(String serverAddress) =>
      api.probeCertificate(serverAddress);

  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
    String certificateFingerprint = '',
  ]) async {
    final result = await api.bootstrap(
      username,
      password,
      serverAddress,
      otpToken,
      certificateFingerprint,
    );
    if (result.ok) {
      authState = AuthState(
        configured: true,
        authenticated: true,
        username: username,
        mfaEnabled: authState?.mfaEnabled ?? false,
      );
      await refresh();
    }
    return result;
  }

  Future<OperationResult> uploadSelectedFile() async {
    final file = await pickUploadFile();
    if (file == null) return const OperationResult(true, '');
    final result = await api.uploadFile(currentPath, file.name, file.bytes);
    if (result.ok) await refreshFiles();
    return result;
  }

  Future<void> downloadFile(String path) {
    final uri = Uri.base.resolveUri(
      Uri(path: '/api/files/download', queryParameters: {'path': path}),
    );
    return launchUrl(uri);
  }

  Future<OperationResult> runAction(
    String target,
    String action, [
    Map<String, String> values = const {},
  ]) async {
    final result = await api.runAction(target, action, values);
    if (result.ok) await refresh();
    return result;
  }

  Future<void> browsePath(String path) async {
    currentPath = path;
    navIndex = 3;
    notifyListeners();
    await refreshFiles();
  }

  Future<OperationResult> runOperation(
    BuildContext context,
    String target,
    String action, [
    Map<String, String> values = const {},
  ]) async {
    final result = await runAction(target, action, values);
    if (context.mounted && result.message.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.message)));
    }
    return result;
  }

  Future<NotificationSettings> loadNotificationSettings() async {
    notificationSettings = await api.loadNotificationSettings();
    notifyListeners();
    return notificationSettings;
  }

  Future<OperationResult> saveNotificationSettings(
    String emailRecipient,
    String webhookUrl,
  ) async {
    final result = await api.saveNotificationSettings(
      emailRecipient,
      webhookUrl,
    );
    if (result.ok) {
      notificationSettings = NotificationSettings(
        emailRecipient: emailRecipient,
        webhookUrl: webhookUrl,
      );
      notifyListeners();
    }
    return result;
  }

  Future<OperationResult> testNotification(String kind) =>
      api.testNotification(kind);

  Future<void> checkUpdates() async {
    updateChecking = true;
    updateState = null;
    notifyListeners();
    try {
      updateState = await api.checkUpdates();
    } catch (_) {
      updateState = const UpdateState(
        checking: false,
        failed: true,
        updateAvailable: false,
        currentVersion: '',
        latestVersion: '',
        releaseUrl: '',
        releasesUrl: '',
      );
    }
    updateChecking = false;
    notifyListeners();
  }
}
