import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';

class SetupPage extends StatefulWidget {
  const SetupPage({super.key});

  @override
  State<SetupPage> createState() => SetupPageState();
}

class SetupPageState extends State<SetupPage> {
  final username = TextEditingController(text: 'truenas_admin');
  final password = TextEditingController();
  final otp = TextEditingController();
  final address = TextEditingController(text: 'https://truenas.local');
  bool working = false;
  bool failed = false;

  Future<void> connect() async {
    setState(() {
      working = true;
      failed = false;
    });
    final result = await context.read<PruneController>().bootstrap(
      username.text,
      password.text,
      address.text,
      otp.text,
    );
    if (mounted) {
      setState(() {
        working = false;
        failed = !result.ok;
      });
    }
  }

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    otp.dispose();
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/icon/icon-1024.png',
                      width: 62,
                      height: 62,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.setupTitle,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.setupIntro,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.connectTrueNAS,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.bootstrapExplanation,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: address,
                      decoration: InputDecoration(
                        labelText: l10n.serverAddress,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: username,
                      decoration: InputDecoration(labelText: l10n.adminUser),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: password,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.adminPassword,
                      ),
                      onSubmitted: (_) => connect(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: otp,
                      decoration: InputDecoration(labelText: l10n.otpToken),
                      onSubmitted: (_) => connect(),
                    ),
                    if (failed) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.connectionFailed,
                        style: const TextStyle(
                          color: PruneTheme.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: working ? null : connect,
                        icon: working
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.link, size: 18),
                        label: Text(
                          working ? l10n.validating : l10n.continueLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
