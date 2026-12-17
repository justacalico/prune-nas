import 'package:flutter/material.dart';

import '../generated/l10n/app_localizations.dart';
import '../theme.dart';

class PageScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  final VoidCallback? onRefresh;

  const PageScaffold({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.children,
    this.actions = const [],
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return buildHeader(context, constraints.maxWidth < 720);
      },
    );
  }

  Widget buildHeader(BuildContext context, bool compact) {
    final theme = Theme.of(context);
    final subtitleStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
    );
    final refresh = onRefresh == null
        ? null
        : IconButton(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: AppLocalizations.of(context)!.refresh,
          );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!compact)
          Text(
            title,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        if (subtitle.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: compact ? 0 : 2),
            child: Text(subtitle, style: subtitleStyle),
          ),
        if (compact && actions.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ],
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(
        compact ? 16 : 24,
        compact ? 8 : 22,
        compact ? 16 : 24,
        28,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: heading),
            if (!compact && actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: actions,
                ),
              ),
            ?refresh,
          ],
        ),
        const SizedBox(height: 20),
        ...children,
        const SizedBox(height: 24),
      ],
    );
  }
}

class EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Panel(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.58),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const DetailRow({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.56),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ActionResultButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Future<void> Function() onPressed;
  final bool filled;

  const ActionResultButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  @override
  State<ActionResultButton> createState() => ActionResultButtonState();
}

class ActionResultButtonState extends State<ActionResultButton> {
  bool running = false;

  Future<void> run() async {
    setState(() => running = true);
    await widget.onPressed();
    if (mounted) setState(() => running = false);
  }

  @override
  Widget build(BuildContext context) {
    final child = running
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 18),
              const SizedBox(width: 8),
              Text(widget.label),
            ],
          );
    if (widget.filled) {
      return FilledButton(onPressed: running ? null : run, child: child);
    }
    return OutlinedButton(onPressed: running ? null : run, child: child);
  }
}
