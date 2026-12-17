import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'prune_api.dart';

class HttpPruneApi implements PruneApi {
  final http.Client client;
  final Uri baseUri;

  HttpPruneApi(this.client, {Uri? baseUri}) : baseUri = baseUri ?? Uri.base;

  Uri _uri(String path, [Map<String, String>? query]) => baseUri.replace(
    path:
        '${baseUri.path.endsWith('/') ? baseUri.path.substring(0, baseUri.path.length - 1) : baseUri.path}$path',
    queryParameters: query,
  );

  Future<Map<String, dynamic>> _json(String path) async {
    final response = await client.get(_uri(path));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Request failed: ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  @override
  Future<AuthState> loadAuthState() async {
    final json = await _json('/api/auth/session');
    return AuthState.fromJson(json);
  }

  @override
  Future<OperationResult> login(
    String username,
    String password, [
    String otpToken = '',
  ]) async {
    final response = await client.post(
      _uri('/api/auth/login'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
        'otp_token': otpToken,
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? body['message'] as String? ?? '',
    );
  }

  @override
  Future<void> logout() async {
    await client.post(_uri('/api/auth/logout'));
  }

  @override
  Future<OperationResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final response = await client.post(
      _uri('/api/security/password'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? '',
    );
  }

  @override
  Future<MfaSetup?> startMfa() async {
    final response = await client.post(_uri('/api/security/mfa/start'));
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    return MfaSetup.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  @override
  Future<OperationResult> enableMfa(String token) async {
    final response = await client.post(
      _uri('/api/security/mfa/enable'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'token': token}),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? '',
    );
  }

  @override
  Future<OperationResult> disableMfa() async {
    final response = await client.post(_uri('/api/security/mfa/disable'));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? '',
    );
  }

  @override
  Future<DashboardData> loadDashboard() async {
    final json = await _json('/api/dashboard');
    return parseDashboard(json);
  }

  @override
  Future<List<FileEntry>> listFiles(String path) async {
    final response = await client.get(_uri('/api/files', {'path': path}));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Request failed: ${response.statusCode}');
    }
    final rows = jsonDecode(response.body) as List<dynamic>;
    return rows
        .map((row) => parseFileEntry(row as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<OperationResult> uploadFile(
    String path,
    String filename,
    List<int> bytes,
  ) async {
    final request = http.MultipartRequest('POST', _uri('/api/files/upload'));
    request.fields['path'] = path;
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    final streamed = await client.send(request);
    final response = await http.Response.fromStream(streamed);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? '',
    );
  }

  @override
  Future<CertificateProbe> probeCertificate(String serverAddress) async {
    final response = await client.post(
      _uri('/api/bootstrap/certificate'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'server_address': serverAddress}),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(body['error'] as String? ?? 'Certificate check failed');
    }
    return CertificateProbe.fromJson(body);
  }

  @override
  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
    String certificateFingerprint = '',
  ]) async {
    final response = await client.post(
      _uri('/api/bootstrap'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
        'server_address': serverAddress,
        'otp_token': otpToken,
        'certificate_fingerprint': certificateFingerprint,
        'trust_certificate': certificateFingerprint.isNotEmpty,
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? body['message'] as String? ?? '',
    );
  }

  @override
  Future<OperationResult> runAction(
    String target,
    String action,
    Map<String, String> values,
  ) async {
    final response = await client.post(
      _uri('/api/actions'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'target': target, 'action': action, 'values': values}),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300 && body['success'] == true,
      body['message'] as String? ?? '',
    );
  }

  @override
  Future<NotificationSettings> loadNotificationSettings() async {
    final json = await _json('/api/notifications');
    return NotificationSettings.fromJson(json);
  }

  @override
  Future<OperationResult> saveNotificationSettings(
    String emailRecipient,
    String webhookUrl,
  ) async {
    final response = await client.post(
      _uri('/api/notifications'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'email_recipient': emailRecipient,
        'webhook_url': webhookUrl,
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? '',
    );
  }

  @override
  Future<OperationResult> testNotification(String kind) async {
    final response = await client.post(
      _uri('/api/notifications/test'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'kind': kind}),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return OperationResult(
      response.statusCode < 300,
      body['error'] as String? ?? '',
    );
  }

  @override
  Future<UpdateState> checkUpdates() async {
    final json = await _json('/api/update-check');
    return UpdateState(
      checking: false,
      failed: json['failed'] == true,
      updateAvailable: json['update_available'] == true,
      currentVersion: json['current_version'] as String? ?? '',
      latestVersion: json['latest_version'] as String? ?? '',
      releaseUrl: json['release_url'] as String? ?? '',
      releasesUrl: json['releases_url'] as String? ?? '',
    );
  }
}

DashboardData parseDashboard(Map<String, dynamic> json) {
  final status = ServerStatus.fromJson(
    json['status'] as Map<String, dynamic>? ?? const {},
  );
  final resources = json['resources'] as Map<String, dynamic>? ?? const {};
  final healthJson = json['health'] as Map<String, dynamic>? ?? const {};
  return DashboardData(
    status: status,
    cpu: parseMetric(
      resources['cpu'] as Map<String, dynamic>? ?? const {},
      0xFF5B8DEF,
    ),
    memory: parseMetric(
      resources['memory'] as Map<String, dynamic>? ?? const {},
      0xFF8B5CF6,
    ),
    pools: parseList(json['pools'], parsePool),
    disks: parseList(json['disks'], parseDisk),
    shares: parseList(json['shares'], parseShare),
    apps: parseList(json['apps'], parseApp),
    vms: parseList(json['vms'], parseVm),
    snapshots: parseList(json['snapshots'], parseSnapshot),
    replications: parseList(json['replications'], parseReplication),
    activity: parseList(json['activity'], parseActivity),
    health: HealthInfo(
      cpuModel: healthJson['cpu_model'] as String? ?? '',
      cpuCores: healthJson['cpu_cores'] as int? ?? 0,
      cpuPercent: (healthJson['cpu_percent'] as num?)?.toDouble() ?? 0,
      memoryPercent: (healthJson['memory_percent'] as num?)?.toDouble() ?? 0,
      memoryText: healthJson['memory_text'] as String? ?? '',
      networkText: healthJson['network_text'] as String? ?? '',
      upsStatus: healthJson['ups_status'] as String? ?? '',
      upsDetail: healthJson['ups_detail'] as String? ?? '',
      advisories: (healthJson['advisories'] as List<dynamic>? ?? const [])
          .cast<String>(),
      uptimeSeconds: healthJson['uptime_seconds'] as int? ?? 0,
    ),
  );
}

List<T> parseList<T>(Object? input, T Function(Map<String, dynamic>) parse) {
  return (input as List<dynamic>? ?? const [])
      .map((row) => parse(row as Map<String, dynamic>))
      .toList();
}

Metric parseMetric(Map<String, dynamic> json, int color) => Metric(
  label: json['label'] as String? ?? '',
  value: (json['value'] as num?)?.toDouble() ?? 0,
  maximum: (json['maximum'] as num?)?.toDouble() ?? 0,
  displayValue: json['display_value'] as String? ?? '',
  detail: json['detail'] as String? ?? '',
  color: Color(color),
);

PoolInfo parsePool(Map<String, dynamic> json) => PoolInfo(
  name: json['name'] as String? ?? '',
  status: json['status'] as String? ?? '',
  size: json['size'] as int? ?? 0,
  used: json['used'] as int? ?? 0,
  free: json['free'] as int? ?? 0,
  layout: json['layout'] as String? ?? '',
  lastScrub: json['last_scrub'] as String? ?? '',
  encrypted: json['encrypted'] == true,
  errors: json['errors'] as int? ?? 0,
);

DiskInfo parseDisk(Map<String, dynamic> json) => DiskInfo(
  name: json['name'] as String? ?? '',
  serial: json['serial'] as String? ?? '',
  pool: json['pool'] as String? ?? '',
  status: json['status'] as String? ?? '',
  size: json['size'] as int? ?? 0,
  temperature: (json['temperature'] as num?)?.round(),
  smartStatus: json['smart_status'] as String? ?? '',
);

ShareInfo parseShare(Map<String, dynamic> json) => ShareInfo(
  name: json['name'] as String? ?? '',
  path: json['path'] as String? ?? '',
  type: json['type'] as String? ?? '',
  publicShare: json['public'] == true,
  timeMachine: json['time_machine'] == true,
  quota: json['quota'] as String? ?? '',
  users: (json['users'] as List<dynamic>? ?? const []).cast<String>(),
);

FileEntry parseFileEntry(Map<String, dynamic> json) => FileEntry(
  name: json['name'] as String? ?? '',
  path: json['path'] as String? ?? '',
  type: json['type'] as String? ?? '',
  size: json['size'] as int? ?? 0,
  modified: json['modified'] as String? ?? '',
  permissions: json['permissions'] as String? ?? '',
);

SnapshotInfo parseSnapshot(Map<String, dynamic> json) => SnapshotInfo(
  id: json['id'] as String? ?? json['name'] as String? ?? '',
  name: json['name'] as String? ?? '',
  dataset: json['dataset'] as String? ?? '',
  created: json['created'] as String? ?? '',
  recursive: json['recursive'] == true,
  retention: json['retention'] as String? ?? '',
);

ReplicationInfo parseReplication(Map<String, dynamic> json) => ReplicationInfo(
  id: json['id'] as int? ?? 0,
  name: json['name'] as String? ?? '',
  source: json['source'] as String? ?? '',
  target: json['target'] as String? ?? '',
  direction: json['direction'] as String? ?? '',
  transport: json['transport'] as String? ?? '',
  lastRun: json['last_run'] as String? ?? '',
  nextRun: json['next_run'] as String? ?? '',
  status: json['status'] as String? ?? '',
);

AppInfo parseApp(Map<String, dynamic> json) => AppInfo(
  id: json['id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  category: json['category'] as String? ?? '',
  version: json['version'] as String? ?? '',
  status: json['status'] as String? ?? '',
  updateAvailable: json['update_available'] == true,
  webUrl: json['web_url'] as String? ?? '',
  description: json['description'] as String? ?? '',
  iconUrl: json['icon_url'] as String? ?? '',
);

VmInfo parseVm(Map<String, dynamic> json) => VmInfo(
  id: json['id'] as String? ?? '',
  name: json['name'] as String? ?? '',
  status: json['status'] as String? ?? '',
  cpus: json['cpus'] as int? ?? 0,
  memoryMb: json['memory_mb'] as int? ?? 0,
  diskGb: json['disk_gb'] as int? ?? 0,
  autostart: json['autostart'] == true,
  os: json['os'] as String? ?? '',
);

ActivityItem parseActivity(Map<String, dynamic> json) => ActivityItem(
  id: json['id'] as String? ?? '',
  title: json['title'] as String? ?? '',
  detail: json['detail'] as String? ?? '',
  level: json['level'] as String? ?? '',
  progress: json['progress'] as int? ?? 0,
  running: json['running'] == true,
  dismissed: json['dismissed'] == true,
  created: json['created'] as String? ?? '',
);
