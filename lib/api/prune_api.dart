import 'models.dart';

abstract class PruneApi {
  Future<AuthState> loadAuthState();
  Future<OperationResult> login(
    String username,
    String password, [
    String otpToken = '',
  ]);
  Future<void> logout();
  Future<DashboardData> loadDashboard();
  Future<List<FileEntry>> listFiles(String path);
  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
  ]);
  Future<OperationResult> runAction(
    String target,
    String action,
    Map<String, String> values,
  );
  Future<UpdateState> checkUpdates();
}
