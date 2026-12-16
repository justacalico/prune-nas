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
  String certificateFingerprint = '';
  bool certificateTrusted = false;

  @override
  void initState() {
    super.initState();
    address.addListener(resetCertificateTrust);
  }

  void resetCertificateTrust() {
    if (certificateFingerprint.isEmpty && !certificateTrusted) return;
    setState(() {
      certificateFingerprint = '';
      certificateTrusted = false;
    });
  }

  Future<void> connect() async {
    setState(() {
      working = true;
      failed = false;
    });
    var fingerprint = '';
    try {
      if (certificateTrusted && certificateFingerprint.isNotEmpty) {
        fingerprint = certificateFingerprint;
      } else {
        final probe = await context.read<PruneController>().probeCertificate(
          address.text.trim(),
        );
        if (!mounted) return;
        if (probe.requiresTrust) {
          setState(() {
            working = false;
            certificateFingerprint = probe.fingerprint;
            certificateTrusted = false;
          });
          return;
        }
      }
      final result = await context.read<PruneController>().bootstrap(
        username.text,
        password.text,
        address.text.trim(),
        otp.text,
        fingerprint,
      );
      if (mounted) {
        setState(() {
          working = false;
          failed = !result.ok;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          working = false;
          failed = true;
        });
      }
    }
  }

  String get groupedFingerprint {
    final groups = <String>[];
    for (var index = 0; index < certificateFingerprint.length; index += 8) {
      final end = index + 8;
      groups.add(
        certificateFingerprint.substring(
          index,
          end > certificateFingerprint.length
              ? certificateFingerprint.length
              : end,
        ),
      );
    }
    return groups.join(' ');
  }

  @override
  void dispose() {
    address.removeListener(resetCertificateTrust);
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
                    if (certificateFingerprint.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: PruneTheme.warning.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: PruneTheme.warning.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.certificateWarningTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.certificateWarningBody,
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.certificateFingerprint,
                              style: theme.textTheme.labelMedium,
                            ),
                            SelectableText(
                              groupedFingerprint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Material(
                              type: MaterialType.transparency,
                              child: CheckboxListTile(
                                value: certificateTrusted,
                                onChanged: (value) {
                                  setState(() {
                                    certificateTrusted = value ?? false;
                                  });
                                },
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(
                                  l10n.trustCertificate,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
                        onPressed:
                            working ||
                                (certificateFingerprint.isNotEmpty &&
                                    !certificateTrusted)
                            ? null
                            : connect,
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
