import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prune/generated/l10n/app_localizations_en.dart';
import 'package:prune/generated/l10n/app_localizations_zh.dart';
import 'package:prune/theme.dart';
import 'package:prune/widgets/page_scaffold.dart';

void main() {
  test('byte, uptime and status formatting', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(12), '12 B');
    expect(formatBytes(1536), '1.5 KiB');
    expect(formatBytes(20 * 1024), '20 KiB');
    expect(formatBytes(2 * 1024 * 1024), '2.0 MiB');
    expect(formatBytes(3 * 1024 * 1024 * 1024), '3.0 GiB');
    expect(formatBytes(4 * 1024 * 1024 * 1024 * 1024), '4.0 TiB');
    expect(formatBytes(5 * 1024 * 1024 * 1024 * 1024 * 1024), '5.0 PiB');
    expect(formatUptime(-5), '0m');
    expect(formatUptime(300), '5m');
    expect(formatUptime(3660), '1h 1m');
    expect(formatUptime(86400), '1d');
    expect(formatUptime(90000), '1d 1h');
    expect(formatUptime(8 * 86400), '1w 1d');
    expect(formatUptime(32 * 86400), '1mo 2d');
    expect(formatUptime(400 * 86400), '1y 1mo');
    expect(formatUptime(1535 * 3600 + 12 * 60), '2mo 3d');
    expect(statusColor('online'), PruneTheme.success);
    expect(statusColor('running'), PruneTheme.success);
    expect(statusColor('healthy'), PruneTheme.success);
    expect(statusColor('passed'), PruneTheme.success);
    expect(statusColor('success'), PruneTheme.success);
    expect(statusColor('info'), PruneTheme.success);
    expect(statusColor('degraded'), PruneTheme.warning);
    expect(statusColor('warning'), PruneTheme.warning);
    expect(statusColor('paused'), PruneTheme.warning);
    expect(statusColor('critical'), PruneTheme.danger);
    expect(statusColor('error'), PruneTheme.danger);
    expect(statusColor('faulted'), PruneTheme.danger);
    expect(statusColor('offline'), PruneTheme.danger);
    expect(statusColor('other'), PruneTheme.accent);
    final en = AppLocalizationsEn();
    expect(statusLabel(en, 'online'), 'Online');
    expect(statusLabel(en, 'running'), 'Running');
    expect(statusLabel(en, 'healthy'), 'Healthy');
    expect(statusLabel(en, 'passed'), 'Passed');
    expect(statusLabel(en, 'success'), 'Success');
    expect(statusLabel(en, 'degraded'), 'Degraded');
    expect(statusLabel(en, 'warning'), 'Warning');
    expect(statusLabel(en, 'paused'), 'Paused');
    expect(statusLabel(en, 'critical'), 'Critical');
    expect(statusLabel(en, 'error'), 'Error');
    expect(statusLabel(en, 'faulted'), 'Faulted');
    expect(statusLabel(en, 'offline'), 'Offline');
    expect(statusLabel(en, 'info'), 'Info');
    expect(statusLabel(en, 'stopped'), 'Stopped');
    expect(statusLabel(en, 'SMB'), 'SMB');
    expect(statusLabel(AppLocalizationsZh(), 'online'), '在线');
  });

  test('theme variants are complete', () {
    expect(PruneTheme.light().scaffoldBackgroundColor, PruneTheme.lightBg);
    expect(PruneTheme.dark().scaffoldBackgroundColor, PruneTheme.darkBg);
    expect(PruneTheme.oled().scaffoldBackgroundColor, Colors.black);
  });

  testWidgets('theme primitives render', (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: PruneTheme.dark(),
        home: Builder(
          builder: (context) {
            captured = context;
            return Scaffold(
              body: Column(
                children: [
                  const Panel(child: Text('panel')),
                  sectionLabel(context, 'section'),
                  const StatusPill(label: 'warning'),
                  const MeterBar(fraction: 2),
                  Switch(value: true, onChanged: (_) {}),
                  Switch(value: false, onChanged: (_) {}),
                  const StatCard(
                    title: 'title',
                    value: 'value',
                    subtitle: 'subtitle',
                    icon: Icons.dns,
                    color: PruneTheme.accent,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    expect(PruneTheme.cardDecoration(captured).color, PruneTheme.darkCard);
    expect(find.text('panel'), findsOneWidget);
    expect(find.text('warning'), findsOneWidget);
  });

  testWidgets('action result button shows progress and completes', (
    tester,
  ) async {
    var ran = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ActionResultButton(
                label: 'Run',
                icon: Icons.play_arrow,
                filled: true,
                onPressed: () async {
                  await Future<void>.delayed(const Duration(milliseconds: 40));
                  ran = true;
                },
              ),
              ActionResultButton(
                label: 'Outlined',
                icon: Icons.play_arrow,
                onPressed: () async {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Run'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(ran, isTrue);
    await tester.tap(find.text('Outlined'));
    await tester.pumpAndSettle();
  });

  testWidgets('detail and empty panels render', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              DetailRow(label: 'label', value: 'value'),
              EmptyPanel(icon: Icons.inbox, title: 'empty', message: 'message'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('label'), findsOneWidget);
    expect(find.text('empty'), findsOneWidget);
  });
}
