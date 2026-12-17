import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class StoragePage extends StatelessWidget {
  const StoragePage({super.key});

  Future<void> createPool(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.createPool,
      fields: [
        OperationField('name', l10n.name),
        OperationField('layout', l10n.raidLayout),
        OperationField('disks', l10n.disks),
      ],
    );
    if (values != null && context.mounted) {
      final disks = values['disks'] ?? '';
      final selectedNames = disks
          .split(RegExp(r'[,\s]+'))
          .where((disk) => disk.isNotEmpty)
          .map((disk) => disk.replaceFirst('/dev/', ''))
          .toSet();
      final serials = context
          .read<PruneController>()
          .dashboard
          ?.disks
          .where((disk) => selectedNames.contains(disk.name))
          .map((disk) => disk.serial)
          .toList();
      final duplicateSerials =
          serials != null &&
          (serials.any((serial) => serial.isEmpty) ||
              serials.length != serials.toSet().length);
      var warning = l10n.confirmPoolBody;
      if (duplicateSerials) {
        warning = '$warning\n\n${l10n.confirmDuplicateSerialsBody}';
        values['allow_duplicate_serials'] = 'true';
      }
      final confirmed = await showDestructiveConfirmDialog(
        context: context,
        body: warning,
      );
      if (confirmed && context.mounted) {
        await context.read<PruneController>().runOperation(
          context,
          'storage',
          'create-pool',
          values,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final data = state.dashboard;
    return PageScaffold(
      title: l10n.navStorage,
      subtitle: l10n.storageSubtitle,
      onRefresh: state.refresh,
      actions: [
        FilledButton.icon(
          onPressed: () => createPool(context),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.createPool),
        ),
      ],
      children: [
        if (data == null)
          EmptyPanel(
            icon: Icons.dns_outlined,
            title: l10n.noDataTitle,
            message: l10n.noDataMessage,
          )
        else ...[
          sectionLabel(context, l10n.pools),
          const SizedBox(height: 12),
          for (final pool in data.pools) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pool.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusPill(
                        label: statusLabel(l10n, pool.status),
                        tone: pool.status,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MeterBar(
                    fraction: pool.usedFraction,
                    color: statusColor(pool.status),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    children: [
                      Text('${l10n.used}: ${formatBytes(pool.used)}'),
                      Text('${l10n.free}: ${formatBytes(pool.free)}'),
                      Text('${l10n.capacity}: ${formatBytes(pool.size)}'),
                      Text('${l10n.raidLayout}: ${pool.layout}'),
                      Text('${l10n.lastScrub}: ${pool.lastScrub}'),
                    ],
                  ),
                  if (state.advancedMode) ...[
                    const Divider(height: 28),
                    DetailRow(
                      label: l10n.encryption,
                      value: pool.encrypted ? l10n.enabled : l10n.disabled,
                    ),
                    DetailRow(label: l10n.errors, value: '${pool.errors}'),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => state.runOperation(
                          context,
                          'pool:${pool.name}',
                          'scrub',
                        ),
                        icon: const Icon(
                          Icons.cleaning_services_outlined,
                          size: 18,
                        ),
                        label: Text(l10n.scrubNow),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 18),
          sectionLabel(context, l10n.disks),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final disk in data.disks)
                  ListTile(
                    leading: Icon(
                      Icons.album_outlined,
                      color: statusColor(disk.status),
                    ),
                    title: Text('${disk.name} · ${formatBytes(disk.size)}'),
                    subtitle: Text(
                      '${disk.serial} · ${disk.pool.isEmpty ? l10n.unused : disk.pool} · ${disk.temperature == null ? l10n.unknown : '${disk.temperature}°C'}',
                    ),
                    trailing: StatusPill(
                      label: statusLabel(l10n, disk.smartStatus),
                      tone: disk.smartStatus,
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
