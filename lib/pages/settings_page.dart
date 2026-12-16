import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/models.dart';
import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> changePassword(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.changePassword,
      fields: [
        OperationField('current', l10n.currentPassword, obscure: true),
        OperationField('next', l10n.newPassword, obscure: true),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().changePassword(
        values['current'] ?? '',
        values['next'] ?? '',
      );
    }
  }

  Future<void> configureMfa(BuildContext context) async {
    final controller = context.read<PruneController>();
    if (controller.authState?.mfaEnabled == true) {
      await controller.disableMfa();
      return;
    }
    final setup = await controller.startMfa();
    if (setup == null || !context.mounted) return;
    final token = await showDialog<String>(
      context: context,
      builder: (context) => MfaDialog(setup: setup),
    );
    if (token != null && context.mounted) {
      await controller.enableMfa(token);
    }
  }

  Future<void> configureNotifications(BuildContext context, String kind) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = context.read<PruneController>();
    final current = await controller.loadNotificationSettings();
    if (!context.mounted) return;
    final email = kind == 'email';
    final values = await showOperationDialog(
      context: context,
      title: email ? l10n.emailNotifications : l10n.webhookNotifications,
      fields: [
        OperationField(
          email ? 'email' : 'webhook',
          email ? l10n.emailRecipient : l10n.webhookUrl,
          initialValue: email ? current.emailRecipient : current.webhookUrl,
        ),
      ],
    );
    if (values != null && context.mounted) {
      await controller.saveNotificationSettings(
        email ? values['email'] ?? '' : current.emailRecipient,
        email ? current.webhookUrl : values['webhook'] ?? '',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final status = state.dashboard?.status;
    return PageScaffold(
      title: l10n.navSettings,
      subtitle: l10n.settingsSubtitle,
      onRefresh: state.refresh,
      children: [
        sectionLabel(context, l10n.preferences),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.theme,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final choice in PruneThemeChoice.values)
                    ChoiceChip(
                      selected: state.themeChoice == choice,
                      onSelected: (_) => state.setThemeChoice(choice),
                      label: Text(switch (choice) {
                        PruneThemeChoice.system => l10n.systemTheme,
                        PruneThemeChoice.light => l10n.lightTheme,
                        PruneThemeChoice.dark => l10n.darkTheme,
                        PruneThemeChoice.oled => l10n.oledTheme,
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                l10n.language,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    selected: state.locale == null,
                    onSelected: (_) => state.setLocale(null),
                    label: Text(l10n.systemDefault),
                  ),
                  ChoiceChip(
                    selected: state.locale?.languageCode == 'en',
                    onSelected: (_) =>
                        state.setLocale(const Locale('en', 'GB')),
                    label: const Text('Traditional English'),
                  ),
                  ChoiceChip(
                    selected: state.locale?.languageCode == 'zh',
                    onSelected: (_) => state.setLocale(const Locale('zh')),
                    label: const Text('简体中文'),
                  ),
                  ChoiceChip(
                    selected: state.locale?.languageCode == 'ru',
                    onSelected: (_) => state.setLocale(const Locale('ru')),
                    label: const Text('Русский'),
                  ),
                  ChoiceChip(
                    selected: state.locale?.languageCode == 'ga',
                    onSelected: (_) => state.setLocale(const Locale('ga')),
                    label: const Text('Gaeilge'),
                  ),
                ],
              ),
              const Divider(height: 30),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: state.advancedMode,
                onChanged: state.setAdvancedMode,
                title: Text(l10n.advancedMode),
                subtitle: Text(l10n.advancedModeDescription),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        sectionLabel(context, l10n.server),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DetailRow(
                label: l10n.trueNasConnection,
                value: status == null
                    ? l10n.unknown
                    : '${status.hostname} · ${status.trueNasVersion}',
              ),
              DetailRow(
                label: l10n.serverAddress,
                value: status?.serverAddress ?? l10n.unknown,
              ),
              if (status?.certificateFingerprint.isNotEmpty == true)
                DetailRow(
                  label: l10n.certificateFingerprint,
                  value: status!.formattedCertificateFingerprint,
                ),
              DetailRow(
                label: l10n.pruneVersion,
                value: status?.pruneVersion ?? l10n.unknown,
              ),
              const Divider(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.osUpdates,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => state.runOperation(
                      context,
                      'system',
                      'check-os-update',
                    ),
                    icon: const Icon(Icons.system_update, size: 18),
                    label: Text(l10n.checkNow),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.osUpdatesDescription,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.58),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        sectionLabel(context, l10n.notifications),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.email_outlined),
                title: Text(l10n.emailNotifications),
                subtitle: Text(l10n.emailNotificationsDescription),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: () => configureNotifications(context, 'email'),
                      child: Text(l10n.configure),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => state.testNotification('email'),
                      child: Text(l10n.test),
                    ),
                  ],
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.webhook_outlined),
                title: Text(l10n.webhookNotifications),
                subtitle: Text(l10n.webhookNotificationsDescription),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          configureNotifications(context, 'webhook'),
                      child: Text(l10n.configure),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => state.testNotification('webhook'),
                      child: Text(l10n.test),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        sectionLabel(context, l10n.pruneUpdates),
        const SizedBox(height: 12),
        UpdatePanel(),
        const SizedBox(height: 18),
        sectionLabel(context, l10n.security),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.password_outlined),
                title: Text(l10n.changePassword),
                trailing: OutlinedButton(
                  onPressed: () => changePassword(context),
                  child: Text(l10n.configure),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(l10n.enableMfa),
                subtitle: Text(l10n.mfaDescription),
                trailing: OutlinedButton(
                  onPressed: () => configureMfa(context),
                  child: Text(
                    state.authState?.mfaEnabled == true
                        ? l10n.disableMfa
                        : l10n.configure,
                  ),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout_rounded),
                title: Text(l10n.signOut),
                trailing: OutlinedButton(
                  onPressed: state.logout,
                  child: Text(l10n.signOut),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class UpdatePanel extends StatelessWidget {
  const UpdatePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    final update = state.updateState;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.checkForUpdates,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (state.updateChecking)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                FilledButton.icon(
                  onPressed: state.checkUpdates,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.checkNow),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (update == null)
            Text(l10n.updateNotChecked)
          else if (update.failed)
            Text(
              l10n.updateCheckFailed,
              style: const TextStyle(color: PruneTheme.danger),
            )
          else if (!update.updateAvailable)
            Text('${l10n.upToDate} · ${update.currentVersion}')
          else ...[
            Text(
              '${l10n.updateAvailable}: ${update.latestVersion}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(update.releaseUrl)),
                  icon: const Icon(Icons.open_in_new, size: 17),
                  label: Text(l10n.viewRelease),
                ),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse(update.releasesUrl)),
                  icon: const Icon(Icons.download_outlined, size: 17),
                  label: Text(l10n.allReleases),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class MfaDialog extends StatefulWidget {
  final MfaSetup setup;

  const MfaDialog({super.key, required this.setup});

  @override
  State<MfaDialog> createState() => MfaDialogState();
}

class MfaDialogState extends State<MfaDialog> {
  final token = TextEditingController();

  @override
  void dispose() {
    token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.mfaSetup),
      content: SizedBox(
        width: 430,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.mfaSecret),
            const SizedBox(height: 12),
            SelectableText(
              widget.setup.secret,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: token,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.authenticationCode),
              onSubmitted: (_) => Navigator.pop(context, token.text),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, token.text),
          child: Text(l10n.enable),
        ),
      ],
    );
  }
}
