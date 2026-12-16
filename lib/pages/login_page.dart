import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> {
  final username = TextEditingController();
  final password = TextEditingController();
  final otp = TextEditingController();
  bool working = false;
  bool failed = false;

  Future<void> signIn() async {
    setState(() {
      working = true;
      failed = false;
    });
    final result = await context.read<PruneController>().login(
      username.text,
      password.text,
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/icon/icon-1024.png',
                      width: 54,
                      height: 54,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.signInTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.signInIntro,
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
              const SizedBox(height: 22),
              Panel(
                child: Column(
                  children: [
                    TextField(
                      controller: username,
                      decoration: InputDecoration(labelText: l10n.username),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: password,
                      obscureText: true,
                      decoration: InputDecoration(labelText: l10n.password),
                      onSubmitted: (_) => signIn(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: otp,
                      decoration: InputDecoration(labelText: l10n.otpToken),
                      onSubmitted: (_) => signIn(),
                    ),
                    if (failed) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.signInFailed,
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
                        onPressed: working ? null : signIn,
                        icon: working
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.login_rounded, size: 18),
                        label: Text(working ? l10n.validating : l10n.signIn),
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
