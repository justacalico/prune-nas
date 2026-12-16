import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'generated/l10n/app_localizations.dart';
import 'landing_controller.dart';
import 'landing_page.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = LandingController();
  await controller.load();
  runApp(PruneLandingApp(controller: controller));
}

class PruneLandingApp extends StatefulWidget {
  final LandingController controller;

  const PruneLandingApp({super.key, required this.controller});

  @override
  State<PruneLandingApp> createState() => _PruneLandingAppState();
}

class _PruneLandingAppState extends State<PruneLandingApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return MaterialApp(
      title: 'Prune',
      debugShowCheckedModeBanner: false,
      theme: LandingTheme.light(),
      darkTheme: controller.darkTheme,
      themeMode: controller.themeMode,
      locale: controller.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: LandingPage(controller: controller),
    );
  }
}
