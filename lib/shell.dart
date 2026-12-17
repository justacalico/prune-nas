import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'generated/l10n/app_localizations.dart';
import 'pages/activity_page.dart';
import 'pages/apps_page.dart';
import 'pages/backups_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/files_page.dart';
import 'pages/folders_page.dart';
import 'pages/health_page.dart';
import 'pages/settings_page.dart';
import 'pages/snapshots_page.dart';
import 'pages/storage_page.dart';
import 'pages/vms_page.dart';
import 'prune_controller.dart';

class NavDestinationSpec {
  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations) label;
  final Widget page;

  const NavDestinationSpec(this.icon, this.selectedIcon, this.label, this.page);
}

List<NavDestinationSpec> destinations(AppLocalizations l10n) => [
  NavDestinationSpec(
    Icons.space_dashboard_outlined,
    Icons.space_dashboard,
    (l) => l.navDashboard,
    const DashboardPage(),
  ),
  NavDestinationSpec(
    Icons.dns_outlined,
    Icons.dns,
    (l) => l.navStorage,
    const StoragePage(),
  ),
  NavDestinationSpec(
    Icons.folder_shared_outlined,
    Icons.folder_shared,
    (l) => l.navFolders,
    const FoldersPage(),
  ),
  NavDestinationSpec(
    Icons.folder_open_outlined,
    Icons.folder_open,
    (l) => l.navFiles,
    const FilesPage(),
  ),
  NavDestinationSpec(
    Icons.photo_camera_outlined,
    Icons.photo_camera,
    (l) => l.navSnapshots,
    const SnapshotsPage(),
  ),
  NavDestinationSpec(
    Icons.backup_outlined,
    Icons.backup,
    (l) => l.navBackups,
    const BackupsPage(),
  ),
  NavDestinationSpec(
    Icons.widgets_outlined,
    Icons.widgets,
    (l) => l.navApps,
    const AppsPage(),
  ),
  NavDestinationSpec(
    Icons.computer_outlined,
    Icons.computer,
    (l) => l.navVms,
    const VmsPage(),
  ),
  NavDestinationSpec(
    Icons.notifications_outlined,
    Icons.notifications,
    (l) => l.navActivity,
    const ActivityPage(),
  ),
  NavDestinationSpec(
    Icons.monitor_heart_outlined,
    Icons.monitor_heart,
    (l) => l.navHealth,
    const HealthPage(),
  ),
  NavDestinationSpec(
    Icons.settings_outlined,
    Icons.settings,
    (l) => l.navSettings,
    const SettingsPage(),
  ),
];

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PruneController>();
    final l10n = AppLocalizations.of(context)!;
    final items = destinations(l10n);
    final index = state.navIndex.clamp(0, items.length - 1);
    final page = IndexedStack(
      index: index,
      children: items.map((d) => d.page).toList(),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 840) {
          return Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: 252,
                  child: PruneSidebar(
                    index: index,
                    items: items,
                    onSelect: state.selectNav,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: Theme.of(context).dividerColor,
                ),
                Expanded(child: page),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(items[index].label(l10n)),
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ),
          drawer: Drawer(
            child: PruneSidebar(
              index: index,
              items: items,
              onSelect: (next) {
                Navigator.of(context).pop();
                state.selectNav(next);
              },
            ),
          ),
          body: page,
        );
      },
    );
  }
}

class PruneSidebar extends StatelessWidget {
  final int index;
  final List<NavDestinationSpec> items;
  final ValueChanged<int> onSelect;

  const PruneSidebar({
    super.key,
    required this.index,
    required this.items,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/icon/icon-1024.png',
                      width: 42,
                      height: 42,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.appTagline,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.55,
                            ),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: items.length,
                itemBuilder: (context, row) {
                  final item = items[row];
                  final startsGroup =
                      row == 1 || row == 4 || row == 6 || row == 8 || row == 10;
                  return Padding(
                    padding: EdgeInsets.only(top: startsGroup ? 10 : 0),
                    child: SidebarRow(
                      icon: row == index ? item.selectedIcon : item.icon,
                      label: item.label(l10n),
                      selected: row == index,
                      onTap: () => onSelect(row),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SidebarRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SidebarRow({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected
        ? scheme.primary
        : scheme.onSurface.withValues(alpha: 0.78);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.14)
            : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          hoverColor: scheme.primary.withValues(alpha: 0.08),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: foreground),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
