import 'package:flutter/material.dart';

import 'generated/l10n/app_localizations.dart';

class PruneTheme {
  static const accent = Color(0xFF5B8DEF);
  static const plum = Color(0xFF8B5CF6);
  static const success = Color(0xFF34C77B);
  static const warning = Color(0xFFE8A33D);
  static const danger = Color(0xFFE15B64);

  static const darkBg = Color(0xFF0C0F14);
  static const darkSurface = Color(0xFF141922);
  static const darkCard = Color(0xFF1A2029);
  static const darkBorder = Color(0xFF262E3B);

  static const lightBg = Color(0xFFF4F5F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE3E6EB);

  static const oledSurface = Color(0xFF0A0D12);
  static const oledCard = Color(0xFF12161D);
  static const oledBorder = Color(0xFF2A323E);

  static ThemeData dark() {
    return base(
      scheme(Brightness.dark, darkSurface, const Color(0xFFE8EAED)),
      scaffold: darkBg,
      card: darkCard,
      divider: darkBorder,
    );
  }

  static ThemeData light() {
    return base(
      scheme(Brightness.light, lightSurface, const Color(0xFF1A1D23)),
      scaffold: lightBg,
      card: lightCard,
      divider: lightBorder,
    );
  }

  static ThemeData oled() {
    return base(
      scheme(Brightness.dark, oledSurface, const Color(0xFFE8EAED)),
      scaffold: Colors.black,
      card: oledCard,
      divider: oledBorder,
    );
  }

  static ColorScheme scheme(
    Brightness brightness,
    Color surface,
    Color onSurface,
  ) {
    return ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
      primary: accent,
      onPrimary: Colors.white,
      secondary: plum,
      error: danger,
      surface: surface,
    ).copyWith(surface: surface, onSurface: onSurface);
  }

  static ThemeData base(
    ColorScheme scheme, {
    required Color scaffold,
    required Color card,
    required Color divider,
  }) {
    final dark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      fontFamilyFallback: const ['Noto Sans SC'],
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardColor: card,
      dividerColor: divider,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      chipTheme: ChipThemeData(
        selectedColor: accent.withValues(alpha: dark ? 0.28 : 0.14),
        checkmarkColor: accent,
        side: BorderSide(color: divider),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
          fontFamily: 'Inter',
          fontFamilyFallback: const ['Noto Sans SC'],
        ),
        secondaryLabelStyle: const TextStyle(
          color: accent,
          fontWeight: FontWeight.w700,
          fontFamily: 'Inter',
          fontFamilyFallback: ['Noto Sans SC'],
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return dark ? const Color(0xFFC5CAD3) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return dark ? const Color(0xFF2C3441) : const Color(0xFFD5DAE1);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: accent),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: divider),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 42),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static BoxDecoration cardDecoration(BuildContext context) {
    final theme = Theme.of(context);
    return BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: theme.dividerColor),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: color ?? theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

Widget sectionLabel(BuildContext context, String text) => Text(
  text.toUpperCase(),
  style: Theme.of(context).textTheme.labelMedium?.copyWith(
    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
    letterSpacing: 0.8,
    fontWeight: FontWeight.w600,
  ),
);

Color statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'online':
    case 'running':
    case 'healthy':
    case 'passed':
    case 'success':
    case 'info':
      return PruneTheme.success;
    case 'degraded':
    case 'warning':
    case 'paused':
      return PruneTheme.warning;
    case 'critical':
    case 'error':
    case 'faulted':
    case 'offline':
      return PruneTheme.danger;
    default:
      return PruneTheme.accent;
  }
}

String statusLabel(AppLocalizations l10n, String status) {
  switch (status.toLowerCase()) {
    case 'online':
      return l10n.statusOnline;
    case 'running':
      return l10n.running;
    case 'healthy':
      return l10n.statusHealthy;
    case 'passed':
      return l10n.statusPassed;
    case 'success':
      return l10n.statusSuccess;
    case 'degraded':
      return l10n.statusDegraded;
    case 'warning':
      return l10n.statusWarning;
    case 'paused':
      return l10n.statusPaused;
    case 'critical':
      return l10n.statusCritical;
    case 'error':
      return l10n.statusError;
    case 'faulted':
      return l10n.statusFaulted;
    case 'offline':
      return l10n.statusOffline;
    case 'info':
      return l10n.statusInfo;
    case 'stopped':
      return l10n.statusStopped;
    default:
      return status;
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final String? tone;

  const StatusPill({super.key, required this.label, this.tone});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(tone ?? label);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class MeterBar extends StatelessWidget {
  final double fraction;
  final Color color;
  final double height;

  const MeterBar({
    super.key,
    required this.fraction,
    this.color = PruneTheme.accent,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = fraction.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.4),
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KiB', 'MiB', 'GiB', 'TiB', 'PiB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 10 || unit == 0 ? 0 : 1)} ${units[unit]}';
}

String formatUptime(int seconds) {
  if (seconds < 0) seconds = 0;
  const minute = 60;
  const hour = 60 * minute;
  const day = 24 * hour;
  const week = 7 * day;
  const month = 30 * day;
  const year = 365 * day;
  if (seconds >= year) {
    final years = seconds ~/ year;
    final months = (seconds % year) ~/ month;
    return months == 0 ? '${years}y' : '${years}y ${months}mo';
  }
  if (seconds >= month) {
    final months = seconds ~/ month;
    final days = (seconds % month) ~/ day;
    return days == 0 ? '${months}mo' : '${months}mo ${days}d';
  }
  if (seconds >= week) {
    final weeks = seconds ~/ week;
    final days = (seconds % week) ~/ day;
    return days == 0 ? '${weeks}w' : '${weeks}w ${days}d';
  }
  if (seconds >= day) {
    final days = seconds ~/ day;
    final hours = (seconds % day) ~/ hour;
    return hours == 0 ? '${days}d' : '${days}d ${hours}h';
  }
  final hours = seconds ~/ hour;
  final minutes = (seconds % hour) ~/ minute;
  if (hours <= 0) return '${minutes}m';
  return '${hours}h ${minutes}m';
}
