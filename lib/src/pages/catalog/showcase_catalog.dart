import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';
import '../../shared/widgets/app_responsive_grid.dart';

/// Shared card grid used by every top-level showcase catalog.
class ShowcaseCatalogGrid extends StatelessWidget {
  const ShowcaseCatalogGrid({
    super.key,
    this.gridKey,
    required this.itemCount,
    required this.itemBuilder,
    this.padding,
  });

  static const double minCardWidth =
      AppResponsiveGridDensity.standardMinItemWidth;
  static const double maxCardWidth =
      AppResponsiveGridDensity.standardMaxItemWidth;
  static const int maxColumns = 8;
  static const double cardExtent = AppResponsiveGridDensity.standardItemExtent;

  final Key? gridKey;
  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final density = AppResponsiveGridDensity.of(context);

    return AppResponsiveGrid(
      key: gridKey,
      density: density,
      padding: padding,
      maxColumns: maxColumns,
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
    this.enabled = true,
    this.badge,
    this.actionLabel = '进入',
  });

  final Key? cardKey;
  final IconData icon;
  final String title;
  final String? englishName;
  final String subtitle;
  final VoidCallback? onTap;
  final bool owned;
  final bool enabled;
  final String? badge;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDesktop = AppUiTokens.usesDesktopLayout(context);
    const cardPadding = EdgeInsets.all(16);

    final card = Card(
      key: cardKey,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: cardPadding,
          child: isDesktop
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 18, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (owned)
                          const ShowcaseCatalogBadge(
                            key: ValueKey('owned-control-badge'),
                            label: '自有',
                            foregroundColor: 'tertiary',
                          )
                        else if (badge != null)
                          ShowcaseCatalogBadge(label: badge!),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          semanticLabel: actionLabel,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (englishName != null) ...[
                      Text(
                        englishName!,
                        maxLines: 1,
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
                  ],
                )
              : Column(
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
                    SizedBox(height: isDesktop ? 8 : 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            actionLabel,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
    if (enabled) {
      return card;
    }
    return Semantics(enabled: false, child: Opacity(opacity: 0.6, child: card));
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
