import 'models.dart';

abstract class PruneApi {
  Future<AuthState> loadAuthState();
  Future<OperationResult> login(
    String username,
    String password, [
    String otpToken = '',
  ]);
  Future<void> logout();
  Future<OperationResult> changePassword(
    String currentPassword,
    String newPassword,
  );
  Future<MfaSetup?> startMfa();
  Future<OperationResult> enableMfa(String token);
  Future<OperationResult> disableMfa();
  Future<DashboardData> loadDashboard();
  Future<List<FileEntry>> listFiles(String path);
  Future<OperationResult> uploadFile(
    String path,
    String filename,
    List<int> bytes,
  );
  Future<CertificateProbe> probeCertificate(String serverAddress);
  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
    String certificateFingerprint = '',
  ]);
  Future<OperationResult> runAction(
    String target,
    String action,
    Map<String, String> values,
  );
  Future<NotificationSettings> loadNotificationSettings();
  Future<OperationResult> saveNotificationSettings(
    String emailRecipient,
    String webhookUrl,
  );
  Future<OperationResult> testNotification(String kind);
  Future<UpdateState> checkUpdates();
}
