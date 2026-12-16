import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class BackupsPage extends StatelessWidget {
  const BackupsPage({super.key});

  Future<void> createReplication(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.newReplication,
      fields: [
        OperationField('name', l10n.name),
        OperationField('source', l10n.source),
        OperationField('target', l10n.target),
        OperationField('transport', l10n.transport),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runAction(
        'backups',
        'create-replication',
        values,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final jobs = state.dashboard?.replications ?? const [];
    return PageScaffold(
      title: l10n.navBackups,
      subtitle: l10n.backupsSubtitle,
      onRefresh: state.refresh,
      actions: [
        FilledButton.icon(
          onPressed: () => createReplication(context),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.newReplication),
        ),
      ],
      children: [
        if (jobs.isEmpty)
          EmptyPanel(
            icon: Icons.backup_outlined,
            title: l10n.noBackupsTitle,
            message: l10n.noBackupsMessage,
          )
        else
          for (final job in jobs) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          job.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusPill(label: job.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DetailRow(label: l10n.source, value: job.source),
                  DetailRow(label: l10n.target, value: job.target),
                  DetailRow(label: l10n.direction, value: job.direction),
                  DetailRow(label: l10n.transport, value: job.transport),
                  DetailRow(label: l10n.lastRun, value: job.lastRun),
                  DetailRow(label: l10n.nextRun, value: job.nextRun),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            state.runAction('replication:${job.name}', 'run'),
                        icon: const Icon(Icons.play_arrow, size: 18),
                        label: Text(l10n.start),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => state.runAction(
                          'replication:${job.name}',
                          'restore',
                        ),
                        icon: const Icon(Icons.restore, size: 18),
                        label: Text(l10n.restore),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}
