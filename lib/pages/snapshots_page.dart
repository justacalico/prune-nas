import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class SnapshotsPage extends StatelessWidget {
  const SnapshotsPage({super.key});

  Future<void> createSnapshot(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.createSnapshot,
      fields: [
        OperationField('dataset', l10n.dataset),
        OperationField('name', l10n.name),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runOperation(
        context,
        'snapshots',
        'create',
        values,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final snapshots = state.dashboard?.snapshots ?? const [];
    return PageScaffold(
      title: l10n.navSnapshots,
      subtitle: l10n.snapshotsSubtitle,
      onRefresh: state.refresh,
      actions: [
        FilledButton.icon(
          onPressed: () => createSnapshot(context),
          icon: const Icon(Icons.add_a_photo_outlined, size: 18),
          label: Text(l10n.createSnapshot),
        ),
      ],
      children: [
        if (snapshots.isEmpty)
          EmptyPanel(
            icon: Icons.photo_camera_outlined,
            title: l10n.noSnapshotsTitle,
            message: l10n.noSnapshotsMessage,
          )
        else
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final snapshot in snapshots)
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: Text(snapshot.name),
                    subtitle: Text(
                      '${snapshot.dataset} · ${snapshot.created} · ${snapshot.retention}',
                    ),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        if (snapshot.recursive)
                          Chip(label: Text(l10n.recursive)),
                        IconButton(
                          onPressed: () async {
                            final confirmed =
                                await showDestructiveConfirmDialog(
                                  context: context,
                                  body: l10n.confirmRollbackBody,
                                );
                            if (confirmed && context.mounted) {
                              await state.runOperation(
                                context,
                                'snapshot:${snapshot.id}',
                                'rollback',
                              );
                            }
                          },
                          icon: const Icon(Icons.restore, size: 19),
                          tooltip: l10n.rollback,
                        ),
                        IconButton(
                          onPressed: () async {
                            final confirmed =
                                await showDestructiveConfirmDialog(
                                  context: context,
                                  body: l10n.confirmSnapshotDeleteBody,
                                );
                            if (confirmed && context.mounted) {
                              await state.runOperation(
                                context,
                                'snapshot:${snapshot.id}',
                                'delete',
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline, size: 19),
                          tooltip: l10n.delete,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
