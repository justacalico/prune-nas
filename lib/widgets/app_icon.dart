import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

bool iconIsSvg(String url) {
  final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
  return path.endsWith('.svg');
}

class AppIcon extends StatelessWidget {
  final String url;
  final String name;
  final double size;

  const AppIcon({
    super.key,
    required this.url,
    required this.name,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = _AppIconFallback(name: name, size: size);
    if (url.isEmpty) return fallback;
    final image = iconIsSvg(url)
        ? SvgPicture.network(
            url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => fallback,
          )
        : Image.network(
            url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => fallback,
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: SizedBox(width: size, height: size, child: image),
    );
  }
}

class _AppIconFallback extends StatelessWidget {
  final String name;
  final double size;

  const _AppIconFallback({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trimmed = name.trim();
    final letter = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: size * 0.46,
          fontWeight: FontWeight.w700,
          color: theme.colorScheme.primary,
          height: 1,
        ),
      ),
    );
  }
}
