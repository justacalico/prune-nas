import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class VmsPage extends StatelessWidget {
  const VmsPage({super.key});

  Future<void> createVm(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final pools = context.read<PruneController>().dashboard?.pools ?? const [];
    final values = await showOperationDialog(
      context: context,
      title: l10n.createVm,
      fields: [
        OperationField('name', l10n.name),
        OperationField('os', l10n.operatingSystem),
        OperationField('memory', l10n.memory, initialValue: '4096'),
        OperationField('cpus', l10n.cpus, initialValue: '2'),
        OperationField(
          'pool',
          l10n.pool,
          initialValue: pools.isEmpty ? '' : pools.first.name,
        ),
        OperationField('disk', l10n.disk, initialValue: '20 GiB'),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runOperation(
        context,
        'vms',
        'create',
        values,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final vms = state.dashboard?.vms ?? const [];
    return PageScaffold(
      title: l10n.navVms,
      subtitle: l10n.vmsSubtitle,
      onRefresh: state.refresh,
      actions: [
        FilledButton.icon(
          onPressed: () => createVm(context),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.createVm),
        ),
      ],
      children: [
        if (vms.isEmpty)
          EmptyPanel(
            icon: Icons.computer_outlined,
            title: l10n.noVmsTitle,
            message: l10n.noVmsMessage,
          )
        else
          for (final vm in vms) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.computer_outlined,
                        color: statusColor(vm.status),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          vm.name,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusPill(
                        label: statusLabel(l10n, vm.status),
                        tone: vm.status,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 18,
                    runSpacing: 8,
                    children: [
                      Text('${l10n.operatingSystem}: ${vm.os}'),
                      Text('${l10n.cpus}: ${vm.cpus}'),
                      Text(
                        '${l10n.memory}: ${(vm.memoryMb / 1024).toStringAsFixed(0)} GiB',
                      ),
                      Text('${l10n.disk}: ${vm.diskGb} GiB'),
                      Text(
                        '${l10n.autostart}: ${vm.autostart ? l10n.enabled : l10n.disabled}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => state.runOperation(
                          context,
                          'vm:${vm.id}',
                          vm.status == 'running' ? 'stop' : 'start',
                        ),
                        icon: Icon(
                          vm.status == 'running'
                              ? Icons.stop
                              : Icons.play_arrow,
                          size: 17,
                        ),
                        label: Text(
                          vm.status == 'running' ? l10n.stop : l10n.start,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => state.runOperation(
                          context,
                          'vm:${vm.id}',
                          'restart',
                        ),
                        icon: const Icon(Icons.restart_alt, size: 17),
                        label: Text(l10n.restart),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            state.runOperation(context, 'vm:${vm.id}', 'clone'),
                        icon: const Icon(Icons.copy_outlined, size: 17),
                        label: Text(l10n.clone),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final confirmed = await showDestructiveConfirmDialog(
                            context: context,
                            body: l10n.confirmVmDeleteBody,
                          );
                          if (confirmed && context.mounted) {
                            await state.runOperation(
                              context,
                              'vm:${vm.id}',
                              'delete',
                            );
                          }
                        },
                        icon: const Icon(Icons.delete_outline, size: 17),
                        label: Text(l10n.delete),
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
