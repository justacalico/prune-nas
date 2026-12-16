import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'api/prune_api.dart';
import 'generated/l10n/app_localizations.dart';
import 'pages/login_page.dart';
import 'pages/setup_page.dart';
import 'prune_controller.dart';
import 'shell.dart';
import 'theme.dart';

class PruneRoot extends StatelessWidget {
  final PruneApi api;
  final PruneController? controller;

  const PruneRoot({super.key, required this.api, this.controller});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PruneController>.value(
      value: controller ?? PruneController(api),
      child: const PruneApp(),
    );
  }
}

class PruneApp extends StatelessWidget {
  const PruneApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PruneController>();
    final darkTheme = state.themeChoice == PruneThemeChoice.oled
        ? PruneTheme.oled()
        : PruneTheme.dark();
    return MaterialApp(
      title: 'Prune',
      debugShowCheckedModeBanner: false,
      theme: PruneTheme.light(),
      darkTheme: darkTheme,
      themeMode: state.themeMode,
      locale: state.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const PruneHome(),
    );
  }
}

class PruneHome extends StatelessWidget {
  const PruneHome({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PruneController>();
    final auth = state.authState;
    if (auth == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.configured) return const SetupPage();
    if (!auth.authenticated) return const LoginPage();
    return const AppShell();
  }
}
