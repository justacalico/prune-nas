import 'models.dart';

abstract class PruneApi {
  Future<DashboardData> loadDashboard();
  Future<List<FileEntry>> listFiles(String path);
  Future<OperationResult> bootstrap(String username, String password, String serverAddress);
  Future<OperationResult> runAction(String target, String action, Map<String, String> values);
  Future<UpdateState> checkUpdates();
}
