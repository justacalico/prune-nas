import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/app_icon.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class AppsPage extends StatelessWidget {
  const AppsPage({super.key});

  Future<void> installApp(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.installApp,
      fields: [
        OperationField('app', l10n.name),
        OperationField('pool', l10n.pool),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runOperation(
        context,
        'apps',
        'install',
        values,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final apps = state.dashboard?.apps ?? const [];
    return PageScaffold(
      title: l10n.navApps,
      subtitle: l10n.appsSubtitle,
      onRefresh: state.refresh,
      actions: [
        FilledButton.icon(
          onPressed: () => installApp(context),
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.installApp),
        ),
      ],
      children: [
        if (apps.isEmpty)
          EmptyPanel(
            icon: Icons.widgets_outlined,
            title: l10n.noAppsTitle,
            message: l10n.noAppsMessage,
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 980 ? 2 : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final app in apps)
                    SizedBox(
                      width: width,
                      child: AppCard(app: app),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class AppCard extends StatelessWidget {
  final AppInfo app;

  const AppCard({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.read<PruneController>();
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(url: app.iconUrl, name: app.name, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${app.category} · ${app.version}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusPill(
                label: statusLabel(l10n, app.status),
                tone: app.status,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            app.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (app.webUrl.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(app.webUrl)),
                  icon: const Icon(Icons.open_in_new, size: 17),
                  label: Text(l10n.openWebUi),
                ),
              OutlinedButton.icon(
                onPressed: () => state.runOperation(
                  context,
                  'app:${app.id}',
                  app.status == 'running' ? 'stop' : 'start',
                ),
                icon: Icon(
                  app.status == 'running' ? Icons.stop : Icons.play_arrow,
                  size: 17,
                ),
                label: Text(app.status == 'running' ? l10n.stop : l10n.start),
              ),
              if (app.updateAvailable)
                OutlinedButton.icon(
                  onPressed: () =>
                      state.runOperation(context, 'app:${app.id}', 'update'),
                  icon: const Icon(Icons.system_update_alt, size: 17),
                  label: Text(l10n.updateApp),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
