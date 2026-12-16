import 'package:flutter/material.dart';

class CertificateProbe {
  final String fingerprint;
  final bool requiresTrust;

  const CertificateProbe({
    required this.fingerprint,
    required this.requiresTrust,
  });

  factory CertificateProbe.fromJson(Map<String, dynamic> json) =>
      CertificateProbe(
        fingerprint: json['fingerprint'] as String? ?? '',
        requiresTrust: json['requires_trust'] == true,
      );
}

class MfaSetup {
  final String secret;
  final String otpauthUrl;

  const MfaSetup({required this.secret, required this.otpauthUrl});

  factory MfaSetup.fromJson(Map<String, dynamic> json) => MfaSetup(
    secret: json['secret'] as String? ?? '',
    otpauthUrl: json['otpauth_url'] as String? ?? '',
  );
}

class NotificationSettings {
  final String emailRecipient;
  final String webhookUrl;

  const NotificationSettings({
    required this.emailRecipient,
    required this.webhookUrl,
  });

  factory NotificationSettings.fromJson(Map<String, dynamic> json) =>
      NotificationSettings(
        emailRecipient: json['email_recipient'] as String? ?? '',
        webhookUrl: json['webhook_url'] as String? ?? '',
      );
}

class AuthState {
  final bool configured;
  final bool authenticated;
  final String username;
  final bool mfaEnabled;

  const AuthState({
    required this.configured,
    required this.authenticated,
    required this.username,
    required this.mfaEnabled,
  });

  factory AuthState.fromJson(Map<String, dynamic> json) => AuthState(
    configured: json['configured'] == true,
    authenticated: json['authenticated'] == true,
    username: json['username'] as String? ?? '',
    mfaEnabled: json['mfa_enabled'] == true,
  );
}

class ServerStatus {
  final bool configured;
  final bool connected;
  final String hostname;
  final String trueNasVersion;
  final String pruneVersion;
  final String serverAddress;
  final String certificateFingerprint;

  const ServerStatus({
    required this.configured,
    required this.connected,
    required this.hostname,
    required this.trueNasVersion,
    required this.pruneVersion,
    required this.serverAddress,
    this.certificateFingerprint = '',
  });

  String get formattedCertificateFingerprint {
    final groups = <String>[];
    for (var index = 0; index < certificateFingerprint.length; index += 8) {
      final end = index + 8;
      groups.add(
        certificateFingerprint.substring(
          index,
          end > certificateFingerprint.length
              ? certificateFingerprint.length
              : end,
        ),
      );
    }
    return groups.join(' ');
  }

  factory ServerStatus.fromJson(Map<String, dynamic> json) => ServerStatus(
    configured: json['configured'] == true,
    connected: json['connected'] == true,
    hostname: json['hostname'] as String? ?? '',
    trueNasVersion: json['truenas_version'] as String? ?? '',
    pruneVersion: json['prune_version'] as String? ?? '',
    serverAddress: json['server_address'] as String? ?? '',
    certificateFingerprint: json['certificate_fingerprint'] as String? ?? '',
  );
}

class Metric {
  final String label;
  final double value;
  final double maximum;
  final String displayValue;
  final String detail;
  final Color color;

  const Metric({
    required this.label,
    required this.value,
    required this.maximum,
    required this.displayValue,
    this.detail = '',
    required this.color,
  });

  double get fraction =>
      maximum <= 0 ? 0 : (value / maximum).clamp(0, 1).toDouble();
}

class PoolInfo {
  final String name;
  final String status;
  final int size;
  final int used;
  final int free;
  final String layout;
  final String lastScrub;
  final bool encrypted;
  final int errors;

  const PoolInfo({
    required this.name,
    required this.status,
    required this.size,
    required this.used,
    required this.free,
    required this.layout,
    required this.lastScrub,
    required this.encrypted,
    required this.errors,
  });

  double get usedFraction => size <= 0 ? 0 : used / size;
}

class DiskInfo {
  final String name;
  final String serial;
  final String pool;
  final String status;
  final int size;
  final int temperature;
  final String smartStatus;

  const DiskInfo({
    required this.name,
    required this.serial,
    required this.pool,
    required this.status,
    required this.size,
    required this.temperature,
    required this.smartStatus,
  });
}

class ShareInfo {
  final String name;
  final String path;
  final String type;
  final bool publicShare;
  final bool timeMachine;
  final String quota;
  final List<String> users;

  const ShareInfo({
    required this.name,
    required this.path,
    required this.type,
    required this.publicShare,
    required this.timeMachine,
    required this.quota,
    required this.users,
  });
}

class FileEntry {
  final String name;
  final String path;
  final String type;
  final int size;
  final String modified;
  final String permissions;

  const FileEntry({
    required this.name,
    required this.path,
    required this.type,
    required this.size,
    required this.modified,
    required this.permissions,
  });

  bool get isDirectory => type == 'directory';
}

class SnapshotInfo {
  final String id;
  final String name;
  final String dataset;
  final String created;
  final bool recursive;
  final String retention;

  const SnapshotInfo({
    required this.id,
    required this.name,
    required this.dataset,
    required this.created,
    required this.recursive,
    required this.retention,
  });
}

class ReplicationInfo {
  final int id;
  final String name;
  final String source;
  final String target;
  final String direction;
  final String transport;
  final String lastRun;
  final String nextRun;
  final String status;

  const ReplicationInfo({
    required this.id,
    required this.name,
    required this.source,
    required this.target,
    required this.direction,
    required this.transport,
    required this.lastRun,
    required this.nextRun,
    required this.status,
  });
}

class AppInfo {
  final String id;
  final String name;
  final String category;
  final String version;
  final String status;
  final bool updateAvailable;
  final String webUrl;
  final String description;

  const AppInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.version,
    required this.status,
    required this.updateAvailable,
    required this.webUrl,
    required this.description,
  });
}

class VmInfo {
  final String id;
  final String name;
  final String status;
  final int cpus;
  final int memoryMb;
  final int diskGb;
  final bool autostart;
  final String os;

  const VmInfo({
    required this.id,
    required this.name,
    required this.status,
    required this.cpus,
    required this.memoryMb,
    required this.diskGb,
    required this.autostart,
    required this.os,
  });
}

class ActivityItem {
  final String id;
  final String title;
  final String detail;
  final String level;
  final int progress;
  final bool running;
  final bool dismissed;
  final String created;

  const ActivityItem({
    required this.id,
    required this.title,
    required this.detail,
    required this.level,
    required this.progress,
    required this.running,
    required this.dismissed,
    required this.created,
  });
}

class HealthInfo {
  final String cpuModel;
  final int cpuCores;
  final double cpuPercent;
  final double memoryPercent;
  final String memoryText;
  final String networkText;
  final String upsStatus;
  final String upsDetail;
  final List<String> advisories;
  final int uptimeSeconds;

  const HealthInfo({
    required this.cpuModel,
    required this.cpuCores,
    required this.cpuPercent,
    required this.memoryPercent,
    required this.memoryText,
    required this.networkText,
    required this.upsStatus,
    required this.upsDetail,
    required this.advisories,
    this.uptimeSeconds = 0,
  });
}

class DashboardData {
  final ServerStatus status;
  final Metric cpu;
  final Metric memory;
  final List<PoolInfo> pools;
  final List<DiskInfo> disks;
  final List<ShareInfo> shares;
  final List<AppInfo> apps;
  final List<VmInfo> vms;
  final List<SnapshotInfo> snapshots;
  final List<ReplicationInfo> replications;
  final List<ActivityItem> activity;
  final HealthInfo health;

  const DashboardData({
    required this.status,
    required this.cpu,
    required this.memory,
    required this.pools,
    required this.disks,
    required this.shares,
    required this.apps,
    required this.vms,
    required this.snapshots,
    required this.replications,
    required this.activity,
    required this.health,
  });

  int get runningJobs => activity.where((item) => item.running).length;
  int get activeAlerts =>
      activity.where((item) => !item.dismissed && item.level != 'info').length;
  int get uptimeSeconds => health.uptimeSeconds;
}

class UpdateState {
  final bool checking;
  final bool failed;
  final bool updateAvailable;
  final String currentVersion;
  final String latestVersion;
  final String releaseUrl;
  final String releasesUrl;

  const UpdateState({
    required this.checking,
    required this.failed,
    required this.updateAvailable,
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseUrl,
    required this.releasesUrl,
  });
}

class OperationResult {
  final bool ok;
  final String message;

  const OperationResult(this.ok, this.message);
}
