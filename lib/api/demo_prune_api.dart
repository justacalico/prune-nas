import 'package:flutter/material.dart';

import 'models.dart';
import 'prune_api.dart';

class DemoPruneApi implements PruneApi {
  final bool configured;
  final bool authenticated;

  const DemoPruneApi({this.configured = true, this.authenticated = true});

  static const status = ServerStatus(
    configured: true,
    connected: true,
    hostname: 'nas.home',
    trueNasVersion: '25.10.9',
    pruneVersion: '0.1.0',
    serverAddress: 'https://nas.home',
  );

  static const pools = [
    PoolInfo(
      name: 'tank',
      status: 'online',
      size: 8000000000000,
      used: 3000000000000,
      free: 5000000000000,
      layout: 'RAIDZ2 · 6 drives',
      lastScrub: '6 days ago',
      encrypted: true,
      errors: 0,
    ),
    PoolInfo(
      name: 'fast',
      status: 'degraded',
      size: 2000000000000,
      used: 1300000000000,
      free: 700000000000,
      layout: 'Mirror · 2 drives',
      lastScrub: 'Yesterday',
      encrypted: false,
      errors: 2,
    ),
  ];

  static const disks = [
    DiskInfo(
      name: 'sda',
      serial: 'WD-1024',
      pool: 'tank',
      status: 'online',
      size: 4000000000000,
      temperature: 34,
      smartStatus: 'passed',
    ),
    DiskInfo(
      name: 'sdb',
      serial: 'WD-1025',
      pool: 'tank',
      status: 'online',
      size: 4000000000000,
      temperature: 35,
      smartStatus: 'passed',
    ),
    DiskInfo(
      name: 'nvme0n1',
      serial: 'NV-991',
      pool: 'fast',
      status: 'degraded',
      size: 2000000000000,
      temperature: 47,
      smartStatus: 'warning',
    ),
  ];

  static const shares = [
    ShareInfo(
      name: 'Media',
      path: '/mnt/tank/media',
      type: 'SMB',
      publicShare: true,
      timeMachine: false,
      quota: '4 TiB',
      users: ['calico', 'family'],
    ),
    ShareInfo(
      name: 'Backups',
      path: '/mnt/tank/backups',
      type: 'SMB',
      publicShare: false,
      timeMachine: true,
      quota: '1 TiB',
      users: ['calico'],
    ),
  ];

  static const apps = [
    AppInfo(
      id: 'jellyfin',
      name: 'Jellyfin',
      category: 'Media',
      version: '10.10.7',
      status: 'running',
      updateAvailable: false,
      webUrl: 'http://nas.home:8096',
      description: 'Media server',
    ),
    AppInfo(
      id: 'immich',
      name: 'Immich',
      category: 'Photos',
      version: '1.118.2',
      status: 'running',
      updateAvailable: true,
      webUrl: 'http://nas.home:2283',
      description: 'Photo backup',
    ),
    AppInfo(
      id: 'home-assistant',
      name: 'Home Assistant',
      category: 'Smart home',
      version: '2025.12.1',
      status: 'stopped',
      updateAvailable: false,
      webUrl: 'http://nas.home:8123',
      description: 'Home automation',
    ),
  ];

  static const vms = [
    VmInfo(
      id: '1',
      name: 'Windows 11',
      status: 'running',
      cpus: 6,
      memoryMb: 12288,
      diskGb: 160,
      autostart: true,
      os: 'Windows',
    ),
    VmInfo(
      id: '2',
      name: 'Home Assistant OS',
      status: 'stopped',
      cpus: 2,
      memoryMb: 4096,
      diskGb: 64,
      autostart: false,
      os: 'Linux',
    ),
  ];

  static const activity = [
    ActivityItem(
      id: '1',
      title: 'Replication finished',
      detail: 'tank/backups copied to offsite',
      level: 'info',
      progress: 100,
      running: false,
      dismissed: true,
      created: '12 minutes ago',
    ),
    ActivityItem(
      id: '2',
      title: 'Disk needs attention',
      detail: 'nvme0n1 reports SMART warnings',
      level: 'warning',
      progress: 0,
      running: false,
      dismissed: false,
      created: '1 hour ago',
    ),
    ActivityItem(
      id: '3',
      title: 'Snapshot pruning',
      detail: 'Removing expired automatic snapshots',
      level: 'info',
      progress: 62,
      running: true,
      dismissed: false,
      created: 'now',
    ),
  ];

  static const snapshots = [
    SnapshotInfo(
      id: 'tank/media@auto-2026-12-16',
      name: 'auto-2026-12-16',
      dataset: 'tank/media',
      created: 'Today 02:00',
      recursive: true,
      retention: '30 days',
    ),
    SnapshotInfo(
      id: 'tank/apps@before-jellyfin-update',
      name: 'before-jellyfin-update',
      dataset: 'tank/apps',
      created: 'Monday 22:10',
      recursive: false,
      retention: 'manual',
    ),
  ];

  static const replications = [
    ReplicationInfo(
      id: 1,
      name: 'Offsite backups',
      source: 'tank/backups',
      target: 'backup-server/tank/backups',
      direction: 'push',
      transport: 'ssh',
      lastRun: 'Today 03:00',
      nextRun: 'Tomorrow 03:00',
      status: 'success',
    ),
    ReplicationInfo(
      id: 2,
      name: 'Local media copy',
      source: 'tank/media',
      target: 'fast/media-copy',
      direction: 'push',
      transport: 'local',
      lastRun: 'Yesterday',
      nextRun: 'Tonight',
      status: 'running',
    ),
  ];

  static const health = HealthInfo(
    cpuModel: 'AMD Ryzen 5',
    cpuCores: 8,
    cpuPercent: 25.4,
    memoryPercent: 50,
    memoryText: '8.0 GiB of 16.0 GiB',
    networkText: '1.0 MiB/s in · 512 KiB/s out',
    upsStatus: 'configured',
    upsDetail: '98% · 41 minutes remaining',
    advisories: ['nvme0n1 has SMART warnings', 'fast is degraded'],
    uptimeSeconds: 3660,
  );

  static DashboardData dashboard({
    bool setupComplete = true,
    String certificateFingerprint = '',
  }) => DashboardData(
    status: ServerStatus(
      configured: setupComplete,
      connected: true,
      hostname: status.hostname,
      trueNasVersion: status.trueNasVersion,
      pruneVersion: status.pruneVersion,
      serverAddress: status.serverAddress,
      certificateFingerprint: certificateFingerprint,
    ),
    cpu: const Metric(
      label: 'CPU',
      value: 25.4,
      maximum: 100,
      displayValue: '25.4%',
      detail: 'AMD Ryzen 5 · 8 cores',
      color: Color(0xFF5B8DEF),
    ),
    memory: const Metric(
      label: 'Memory',
      value: 8,
      maximum: 16,
      displayValue: '8.0 GiB of 16.0 GiB',
      detail: '50% used',
      color: Color(0xFF8B5CF6),
    ),
    pools: pools,
    disks: disks,
    shares: shares,
    apps: apps,
    vms: vms,
    snapshots: snapshots,
    replications: replications,
    activity: activity,
    health: health,
  );

  @override
  Future<DashboardData> loadDashboard() async =>
      dashboard(setupComplete: configured);

  @override
  Future<List<FileEntry>> listFiles(String path) async => const [
    FileEntry(
      name: 'Movies',
      path: '/mnt/tank/media/Movies',
      type: 'directory',
      size: 0,
      modified: 'Today 10:24',
      permissions: 'rw-r--r--',
    ),
    FileEntry(
      name: 'Shows',
      path: '/mnt/tank/media/Shows',
      type: 'directory',
      size: 0,
      modified: 'Yesterday',
      permissions: 'rw-r--r--',
    ),
    FileEntry(
      name: 'backup-notes.txt',
      path: '/mnt/tank/media/backup-notes.txt',
      type: 'file',
      size: 2048,
      modified: 'Monday',
      permissions: 'rw-r--r--',
    ),
  ];

  @override
  Future<OperationResult> uploadFile(
    String path,
    String filename,
    List<int> bytes,
  ) async {
    if (filename.isEmpty || bytes.isEmpty) {
      return const OperationResult(false, 'empty-file');
    }
    return const OperationResult(true, 'uploaded');
  }

  @override
  Future<AuthState> loadAuthState() async => AuthState(
    configured: configured,
    authenticated: configured && authenticated,
    username: 'owner',
    mfaEnabled: false,
  );

  @override
  Future<OperationResult> login(
    String username,
    String password, [
    String otpToken = '',
  ]) async {
    if (username.isEmpty || password.isEmpty) {
      return const OperationResult(false, 'missing');
    }
    return const OperationResult(true, 'signed-in');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<OperationResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    if (currentPassword.isEmpty || newPassword.length < 8) {
      return const OperationResult(false, 'invalid-password');
    }
    return const OperationResult(true, 'changed');
  }

  @override
  Future<MfaSetup?> startMfa() async => const MfaSetup(
    secret: 'OBWGC2LOFVZXI4TJNZTS243FMNZGK5BNGEZDG',
    otpauthUrl: 'otpauth://totp/Prune:owner?secret=OBWGC2LOFVZXI4TJNZTS243FMNZGK5BNGEZDG',
  );

  @override
  Future<OperationResult> enableMfa(String token) async {
    if (token.isEmpty) return const OperationResult(false, 'missing-token');
    return const OperationResult(true, 'enabled');
  }

  @override
  Future<OperationResult> disableMfa() async =>
      const OperationResult(true, 'disabled');

  @override
  Future<CertificateProbe> probeCertificate(String serverAddress) async {
    if (serverAddress.isEmpty) throw StateError('missing-address');
    return const CertificateProbe(fingerprint: '', requiresTrust: false);
  }

  @override
  Future<OperationResult> bootstrap(
    String username,
    String password,
    String serverAddress, [
    String otpToken = '',
    String certificateFingerprint = '',
  ]) async {
    if (username.isEmpty || password.isEmpty || serverAddress.isEmpty) {
      return const OperationResult(false, 'missing');
    }
    return const OperationResult(true, 'connected');
  }

  @override
  Future<OperationResult> runAction(
    String target,
    String action,
    Map<String, String> values,
  ) async => const OperationResult(true, 'started');

  @override
  Future<NotificationSettings> loadNotificationSettings() async =>
      const NotificationSettings(
        emailRecipient: 'owner@example.com',
        webhookUrl: 'https://example.com/hook',
      );

  @override
  Future<OperationResult> saveNotificationSettings(
    String emailRecipient,
    String webhookUrl,
  ) async => const OperationResult(true, 'saved');

  @override
  Future<OperationResult> testNotification(String kind) async =>
      const OperationResult(true, 'sent');

  @override
  Future<UpdateState> checkUpdates() async => const UpdateState(
    checking: false,
    failed: false,
    updateAvailable: true,
    currentVersion: '0.1.0',
    latestVersion: '0.2.0',
    releaseUrl: 'https://gitlab.com/HttpAnimations/prune-nas/-/releases/v0.2.0',
    releasesUrl: 'https://gitlab.com/HttpAnimations/prune-nas/-/releases',
  );
}
