import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/page_scaffold.dart';

class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final items = state.dashboard?.activity ?? const [];
    return PageScaffold(
      title: l10n.navActivity,
      subtitle: l10n.activitySubtitle,
      onRefresh: state.refresh,
      children: [
        if (items.isEmpty)
          EmptyPanel(
            icon: Icons.notifications_none,
            title: l10n.noActivityTitle,
            message: l10n.noActivityMessage,
          )
        else
          for (final item in items) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        item.running
                            ? Icons.sync
                            : item.level == 'warning'
                            ? Icons.warning_amber_rounded
                            : Icons.info_outline,
                        color: statusColor(item.level),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusPill(
                        label: item.running
                            ? l10n.running
                            : statusLabel(l10n, item.level),
                        tone: item.running ? 'running' : item.level,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.detail,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.62),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.created,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.48),
                    ),
                  ),
                  if (item.running) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: item.progress / 100,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    const SizedBox(height: 4),
                    Text('${item.progress}%'),
                  ],
                  if (!item.dismissed) ...[
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => state.runOperation(
                        context,
                        'activity:${item.id}',
                        'dismiss',
                      ),
                      child: Text(l10n.dismiss),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}
