import 'package:flutter/material.dart';

import '../../shared/widgets/app_responsive_grid.dart';

/// Shared card grid used by every top-level showcase catalog.
class ShowcaseCatalogGrid extends StatelessWidget {
  const ShowcaseCatalogGrid({
    super.key,
    this.gridKey,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 32),
  });

  static const double minCardWidth = 260;
  static const double maxCardWidth = 320;
  static const int maxColumns = 8;
  static const double cardExtent = 240;

  final Key? gridKey;
  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return AppResponsiveGrid(
      key: gridKey,
      padding: padding,
      minItemWidth: minCardWidth,
      maxItemWidth: maxCardWidth,
      maxColumns: maxColumns,
      itemExtent: cardExtent,
      scaleWithText: true,
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

class ShowcaseCatalogCard extends StatelessWidget {
  const ShowcaseCatalogCard({
    super.key,
    this.cardKey,
    required this.icon,
    required this.title,
    this.englishName,
    required this.subtitle,
    required this.onTap,
    this.owned = false,
    this.badge,
    this.actionLabel = '进入',
  });

  final Key? cardKey;
  final IconData icon;
  final String title;
  final String? englishName;
  final String subtitle;
  final VoidCallback onTap;
  final bool owned;
  final String? badge;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      key: cardKey,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: colors.primary),
                  const Spacer(),
                  if (owned)
                    const ShowcaseCatalogBadge(
                      key: ValueKey('owned-control-badge'),
                      label: '自有',
                      foregroundColor: 'tertiary',
                    )
                  else if (badge != null)
                    ShowcaseCatalogBadge(label: badge!),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              if (englishName != null) ...[
                Text(
                  englishName!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(actionLabel, style: theme.textTheme.labelLarge),
                  const Spacer(),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShowcaseCatalogBadge extends StatelessWidget {
  const ShowcaseCatalogBadge({
    super.key,
    required this.label,
    this.foregroundColor = 'secondary',
  });

  final String label;
  final String foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (foregroundColor) {
      'tertiary' => (colors.tertiary, colors.onTertiary),
      _ => (colors.secondaryContainer, colors.onSecondaryContainer),
    };
    return Semantics(
      label: label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
