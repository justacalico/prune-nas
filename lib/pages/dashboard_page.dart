import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/page_scaffold.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final data = state.dashboard;
    if (data == null) {
      return PageScaffold(
        title: l10n.navDashboard,
        onRefresh: state.loading ? null : state.refresh,
        children: [
          EmptyPanel(
            icon: Icons.cloud_off_outlined,
            title: l10n.noDataTitle,
            message: l10n.noDataMessage,
          ),
        ],
      );
    }
    return PageScaffold(
      title: l10n.navDashboard,
      subtitle:
          '${data.status.hostname} · TrueNAS ${data.status.trueNasVersion}',
      onRefresh: state.refresh,
      children: [
        if (data.activeAlerts > 0) ...[
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: PruneTheme.warning,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${data.activeAlerts} ${l10n.activeAlerts}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => state.selectNav(8),
                  child: Text(l10n.view),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > 900
                ? 4
                : constraints.maxWidth > 560
                ? 2
                : 1;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: constraints.maxWidth > 560 ? 2.6 : 3.2,
              children: [
                StatCard(
                  title: l10n.storagePools,
                  value: '${data.pools.length}',
                  subtitle:
                      '${data.pools.where((p) => p.status == 'online').length} ${l10n.healthy}',
                  icon: Icons.dns_outlined,
                  color: PruneTheme.accent,
                ),
                StatCard(
                  title: l10n.totalStorage,
                  value: formatBytes(
                    data.pools.fold(0, (sum, p) => sum + p.size),
                  ),
                  subtitle:
                      '${formatBytes(data.pools.fold(0, (sum, p) => sum + p.used))} ${l10n.used}',
                  icon: Icons.storage_outlined,
                  color: PruneTheme.plum,
                ),
                StatCard(
                  title: l10n.shares,
                  value: '${data.shares.length}',
                  subtitle: '${data.apps.length} ${l10n.appsLower}',
                  icon: Icons.folder_shared_outlined,
                  color: PruneTheme.success,
                ),
                StatCard(
                  title: l10n.uptime,
                  value: formatUptime(data.uptimeSeconds),
                  subtitle: data.runningJobs == 0
                      ? l10n.noJobsRunning
                      : '${data.runningJobs} ${l10n.runningJobs}',
                  icon: Icons.schedule_outlined,
                  color: PruneTheme.warning,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 760;
            final resources = ResourcePanel(data: data);
            final storage = StorageSummaryPanel(data: data);
            if (!wide) {
              return Column(
                children: [resources, const SizedBox(height: 16), storage],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: resources),
                const SizedBox(width: 16),
                Expanded(child: storage),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 760;
            final apps = AppsSummaryPanel(data: data);
            final disks = DisksSummaryPanel(data: data);
            if (!wide) {
              return Column(
                children: [apps, const SizedBox(height: 16), disks],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: apps),
                const SizedBox(width: 16),
                Expanded(child: disks),
              ],
            );
          },
        ),
      ],
    );
  }
}

class ResourcePanel extends StatelessWidget {
  final DashboardData data;

  const ResourcePanel({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionLabel(context, l10n.system),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: Text(l10n.cpu)),
              Text(data.cpu.displayValue),
            ],
          ),
          const SizedBox(height: 8),
          MeterBar(fraction: data.cpu.fraction, color: data.cpu.color),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: Text(l10n.memory)),
              Text(data.memory.displayValue),
            ],
          ),
          const SizedBox(height: 8),
          MeterBar(fraction: data.memory.fraction, color: data.memory.color),
          const SizedBox(height: 14),
          Text(
            data.health.networkText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${data.health.cpuModel} · ${data.health.cpuCores} ${l10n.cores}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
        ],
      ),
    );
  }
}

class StorageSummaryPanel extends StatelessWidget {
  final DashboardData data;

  const StorageSummaryPanel({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionLabel(context, l10n.storage),
          const SizedBox(height: 14),
          for (final pool in data.pools.take(2)) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    pool.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                StatusPill(label: pool.status),
              ],
            ),
            const SizedBox(height: 8),
            MeterBar(
              fraction: pool.usedFraction,
              color: statusColor(pool.status),
            ),
            const SizedBox(height: 6),
            Text(
              '${formatBytes(pool.used)} / ${formatBytes(pool.size)} · ${formatBytes(pool.free)} ${l10n.free}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class AppsSummaryPanel extends StatelessWidget {
  final DashboardData data;

  const AppsSummaryPanel({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionLabel(context, l10n.appsLower),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final app in data.apps)
                Chip(
                  avatar: AppIcon(url: app.iconUrl, name: app.name, size: 18),
                  label: Text(app.name),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.only(left: 4, right: 2),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class DisksSummaryPanel extends StatelessWidget {
  final DashboardData data;

  const DisksSummaryPanel({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final unhealthy = data.disks
        .where((disk) => disk.status != 'online')
        .length;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionLabel(context, l10n.disks),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DiskCount(
                  value: '${data.disks.length}',
                  label: l10n.installed,
                ),
              ),
              Expanded(
                child: DiskCount(
                  value:
                      '${data.disks.where((disk) => disk.pool.isNotEmpty).length}',
                  label: l10n.inPools,
                ),
              ),
              Expanded(
                child: DiskCount(
                  value: '$unhealthy',
                  label: l10n.needsAttention,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DiskCount extends StatelessWidget {
  final String value;
  final String label;

  const DiskCount({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}
