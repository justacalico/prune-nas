import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class FoldersPage extends StatelessWidget {
  const FoldersPage({super.key});

  Future<void> createFolder(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.newFolder,
      fields: [
        OperationField('name', l10n.name),
        OperationField('pool', l10n.pool),
        OperationField('quota', l10n.quota),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runAction(
        'folders',
        'create-folder',
        values,
      );
    }
  }

  Future<void> createUser(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.newUser,
      fields: [
        OperationField('username', l10n.username),
        OperationField('password', l10n.password, obscure: true),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runAction(
        'folders',
        'create-user',
        values,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final shares = state.dashboard?.shares ?? const [];
    return PageScaffold(
      title: l10n.navFolders,
      subtitle: l10n.foldersSubtitle,
      onRefresh: state.refresh,
      actions: [
        OutlinedButton.icon(
          onPressed: () => createUser(context),
          icon: const Icon(Icons.person_add_outlined, size: 18),
          label: Text(l10n.newUser),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => createFolder(context),
          icon: const Icon(Icons.create_new_folder_outlined, size: 18),
          label: Text(l10n.newFolder),
        ),
      ],
      children: [
        if (shares.isEmpty)
          EmptyPanel(
            icon: Icons.folder_shared_outlined,
            title: l10n.noFoldersTitle,
            message: l10n.noFoldersMessage,
          )
        else
          for (final share in shares) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: PruneTheme.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          share.publicShare
                              ? Icons.folder_shared_outlined
                              : Icons.lock_outline,
                          color: PruneTheme.accent,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              share.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              share.path,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.55),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      StatusPill(label: share.type),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        label: Text(
                          share.publicShare
                              ? l10n.publicFolder
                              : l10n.privateFolder,
                        ),
                      ),
                      if (share.timeMachine)
                        Chip(label: Text(l10n.timeMachine)),
                      Chip(label: Text('${l10n.quota}: ${share.quota}')),
                      for (final user in share.users)
                        Chip(
                          avatar: const Icon(Icons.person_outline, size: 16),
                          label: Text(user),
                        ),
                    ],
                  ),
                  if (state.advancedMode) ...[
                    const Divider(height: 28),
                    DetailRow(label: l10n.path, value: share.path),
                    DetailRow(
                      label: l10n.permissions,
                      value: '${l10n.readAccess} / ${l10n.writeAccess}',
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            state.runAction('share:${share.name}', 'edit'),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(l10n.edit),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            state.runAction('share:${share.name}', 'browse'),
                        icon: const Icon(Icons.folder_open_outlined, size: 18),
                        label: Text(l10n.browse),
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
