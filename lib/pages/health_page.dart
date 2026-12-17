import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/page_scaffold.dart';

class HealthPage extends StatelessWidget {
  const HealthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final data = state.dashboard;
    final health = data?.health;
    return PageScaffold(
      title: l10n.navHealth,
      subtitle: l10n.healthSubtitle,
      onRefresh: state.refresh,
      actions: const [],
      children: [
        if (health == null || data == null)
          EmptyPanel(
            icon: Icons.monitor_heart_outlined,
            title: l10n.noDataTitle,
            message: l10n.noDataMessage,
          )
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 780;
              final system = Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel(context, l10n.system),
                    const SizedBox(height: 14),
                    DetailRow(
                      label: l10n.cpu,
                      value: '${health.cpuModel} · ${health.cpuPercent}%',
                    ),
                    DetailRow(label: l10n.memory, value: health.memoryText),
                    DetailRow(label: l10n.network, value: health.networkText),
                  ],
                ),
              );
              final upsStatus = switch (health.upsStatus) {
                'configured' => l10n.upsConfigured,
                'not_configured' => l10n.upsNotConfigured,
                _ => health.upsStatus,
              };
              final upsDetail =
                  health.upsDetail.isEmpty &&
                      health.upsStatus == 'not_configured'
                  ? l10n.noUpsConfigured
                  : health.upsDetail;
              final ups = Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionLabel(context, l10n.ups),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            upsStatus,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusPill(
                          label: upsStatus,
                          tone: switch (health.upsStatus) {
                            'configured' => 'healthy',
                            'not_configured' => 'warning',
                            _ => health.upsStatus,
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(upsDetail),
                  ],
                ),
              );
              if (!wide) {
                return Column(
                  children: [system, const SizedBox(height: 16), ups],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: system),
                    const SizedBox(width: 16),
                    Expanded(child: ups),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          sectionLabel(context, l10n.temperatures),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final disk in data.disks)
                  ListTile(
                    leading: Icon(
                      Icons.thermostat,
                      color: disk.temperature == null
                          ? Theme.of(context).colorScheme.onSurface
                                .withValues(alpha: 0.45)
                          : (disk.temperature ?? 0) > 45
                          ? PruneTheme.warning
                          : PruneTheme.success,
                    ),
                    title: Text(disk.name),
                    subtitle: Text('${disk.smartStatus} · ${disk.pool}'),
                    trailing: Text(
                      disk.temperature == null
                          ? l10n.unknown
                          : '${disk.temperature}°C',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          sectionLabel(context, l10n.advisories),
          const SizedBox(height: 12),
          Panel(
            child: health.advisories.isEmpty
                ? Text(l10n.noIssues)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final advisory in health.advisories)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: PruneTheme.warning,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(advisory)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }
}
