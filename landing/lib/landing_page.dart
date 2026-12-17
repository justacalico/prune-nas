import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'generated/l10n/app_localizations.dart';
import 'landing_controller.dart';

const releasesUrl = 'https://gitlab.com/HttpAnimations/prune-nas/-/releases';
const sourceUrl = 'https://gitlab.com/HttpAnimations/prune-nas';

class LandingPage extends StatelessWidget {
  final LandingController controller;

  const LandingPage({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final wide = MediaQuery.sizeOf(context).width > 920;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: LandingHeader(controller: controller)),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 28),
                      if (wide)
                        const Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: HeroCopy()),
                            SizedBox(width: 48),
                            Expanded(child: ShowcaseVisual()),
                          ],
                        )
                      else
                        const Column(
                          children: [
                            HeroCopy(),
                            SizedBox(height: 36),
                            ShowcaseVisual(),
                          ],
                        ),
                      const SizedBox(height: 72),
                      FeatureGrid(wide: wide),
                      const SizedBox(height: 72),
                      DownloadSection(key: downloadSectionKey),
                      const SizedBox(height: 36),
                      const LandingFooter(),
                      const SizedBox(height: 48),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: wide
          ? null
          : FloatingActionButton.extended(
              onPressed: () => launchUrl(Uri.parse(releasesUrl)),
              icon: const Icon(Icons.download_rounded),
              label: Text(l10n.download),
            ),
    );
  }
}

final downloadSectionKey = GlobalKey();

class LandingHeader extends StatelessWidget {
  final LandingController controller;

  const LandingHeader({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tight = constraints.maxWidth < 720;
              return Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/icon/icon-1024.png',
                      width: 32,
                      height: 32,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Prune',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  ThemeMenu(controller: controller),
                  LanguageMenu(controller: controller),
                  if (tight)
                    IconButton(
                      tooltip: l10n.source,
                      onPressed: () => launchUrl(Uri.parse(sourceUrl)),
                      icon: const Icon(Icons.code_rounded),
                    )
                  else
                    TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(sourceUrl)),
                      icon: const Icon(Icons.code_rounded, size: 18),
                      label: Text(l10n.source),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class ThemeMenu extends StatelessWidget {
  final LandingController controller;

  const ThemeMenu({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = {
      LandingThemeChoice.system: l10n.system,
      LandingThemeChoice.light: l10n.light,
      LandingThemeChoice.dark: l10n.dark,
      LandingThemeChoice.oled: l10n.oled,
    };
    return PopupMenuButton<LandingThemeChoice>(
      tooltip: l10n.theme,
      icon: const Icon(Icons.contrast_rounded),
      initialValue: controller.themeChoice,
      onSelected: controller.setTheme,
      itemBuilder: (context) => labels.entries
          .map(
            (entry) =>
                PopupMenuItem(value: entry.key, child: Text(entry.value)),
          )
          .toList(),
    );
  }
}

class LanguageMenu extends StatelessWidget {
  final LandingController controller;

  const LanguageMenu({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final languages = <Locale?, String>{
      null: l10n.system,
      const Locale('en'): l10n.english,
      const Locale('en', 'GB'): l10n.traditionalEnglish,
      const Locale('zh'): l10n.chinese,
      const Locale('ru'): l10n.russian,
      const Locale('ga'): l10n.irish,
    };
    return PopupMenuButton<Locale?>(
      tooltip: l10n.language,
      icon: const Icon(Icons.translate_rounded),
      onSelected: controller.setLocale,
      itemBuilder: (context) => languages.entries
          .map(
            (entry) =>
                PopupMenuItem(value: entry.key, child: Text(entry.value)),
          )
          .toList(),
    );
  }
}

class HeroCopy extends StatelessWidget {
  const HeroCopy({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            l10n.localTitle,
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          l10n.tagline,
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.05,
            letterSpacing: -1.2,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          l10n.intro,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton.icon(
              onPressed: () => Scrollable.ensureVisible(
                downloadSectionKey.currentContext!,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
              ),
              icon: const Icon(Icons.download_rounded),
              label: Text(l10n.getStarted),
            ),
            OutlinedButton.icon(
              onPressed: () => launchUrl(Uri.base.resolve('app/')),
              icon: const Icon(Icons.play_circle_outline_rounded),
              label: Text(l10n.openDemo),
            ),
          ],
        ),
      ],
    );
  }
}

class ShowcaseVisual extends StatelessWidget {
  const ShowcaseVisual({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 40,
            offset: const Offset(0, 24),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              for (final color in [Colors.red, Colors.amber, Colors.green])
                Container(
                  width: 11,
                  height: 11,
                  margin: const EdgeInsets.only(right: 7),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              const Spacer(),
              Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/showcase-dashboard.png',
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatusPill(
                  icon: Icons.storage_rounded,
                  label: l10n.heroPool,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatusPill(
                  icon: Icons.space_dashboard_rounded,
                  label: l10n.heroStorage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: StatusPill(
                  icon: Icons.history_rounded,
                  label: l10n.heroSnapshots,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatusPill(
                  icon: Icons.apps_rounded,
                  label: l10n.heroApps,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const StatusPill({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class FeatureGrid extends StatelessWidget {
  final bool wide;

  const FeatureGrid({super.key, required this.wide});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final features = [
      (Icons.storage_rounded, l10n.storageTitle, l10n.storageBody),
      (Icons.folder_shared_rounded, l10n.filesTitle, l10n.filesBody),
      (Icons.apps_rounded, l10n.appsTitle, l10n.appsBody),
      (Icons.home_rounded, l10n.localTitle, l10n.localBody),
    ];
    final cards = [
      for (final feature in features)
        FeatureCard(icon: feature.$1, title: feature.$2, body: feature.$3),
    ];
    if (!wide) {
      return Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            cards[i],
          ],
        ],
      );
    }
    return Column(
      children: [
        for (var i = 0; i < cards.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[i]),
              const SizedBox(width: 16),
              Expanded(child: cards[i + 1]),
            ],
          ),
        ],
      ],
    );
  }
}

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class LandingFooter extends StatelessWidget {
  const LandingFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
    );
    return Row(
      children: [
        Expanded(child: Text(l10n.localBody, style: muted)),
        TextButton.icon(
          onPressed: () => launchUrl(Uri.parse(sourceUrl)),
          icon: const Icon(Icons.code_rounded, size: 18),
          label: Text(l10n.source),
        ),
      ],
    );
  }
}

class DownloadSection extends StatefulWidget {
  const DownloadSection({super.key});

  @override
  State<DownloadSection> createState() => _DownloadSectionState();
}

class _DownloadSectionState extends State<DownloadSection> {
  late final Future<List<ReleaseAsset>> assets = loadAssets();

  Future<List<ReleaseAsset>> loadAssets() async {
    final response = await http.get(
      Uri.parse(
        'https://gitlab.com/api/v4/projects/90397877/releases?per_page=1',
      ),
    );
    if (response.statusCode != 200) return [];
    final releases = jsonDecode(response.body) as List<dynamic>;
    if (releases.isEmpty) return [];
    final links = releases.first['assets']?['links'] as List<dynamic>? ?? [];
    return [
      for (final link in links)
        ReleaseAsset(
          name: link['name'] as String? ?? '',
          url: assetUrl(
            link['direct_asset_path'] as String? ??
                link['url'] as String? ??
                '',
          ),
        ),
    ].where((asset) => asset.name.isNotEmpty && asset.url.isNotEmpty).toList();
  }

  String assetUrl(String value) {
    if (value.startsWith('http')) return value;
    if (value.isEmpty) return value;
    return 'https://gitlab.com$value';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.dividerColor),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.download,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          FutureBuilder<List<ReleaseAsset>>(
            future: assets,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return Text(l10n.loadingReleases);
              final items = snapshot.data!;
              if (items.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.noReleases,
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ReleaseButton(name: l10n.releaseNotes, url: releasesUrl),
                  ],
                );
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final asset in items)
                    ReleaseButton(name: asset.name, url: asset.url),
                  ReleaseButton(name: l10n.releaseNotes, url: releasesUrl),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class ReleaseAsset {
  final String name;
  final String url;

  ReleaseAsset({required this.name, required this.url});
}

class ReleaseButton extends StatelessWidget {
  final String name;
  final String url;

  const ReleaseButton({super.key, required this.name, required this.url});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => launchUrl(Uri.parse(url)),
      icon: const Icon(Icons.download_rounded, size: 18),
      label: Text(name),
    );
  }
}
