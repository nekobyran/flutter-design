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

  static const double minCardWidth = 260;
  static const double maxCardWidth = 320;
  static const int maxColumns = 8;
  static const double cardExtent = 240;

  static const double desktopMinCardWidth = 220;
  static const double desktopMaxCardWidth = 280;
  static const double desktopCardExtent = 136;

  final Key? gridKey;
  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final isDesktop = AppUiTokens.usesDesktopLayout(context);
    final minWidth = isDesktop ? desktopMinCardWidth : minCardWidth;
    final maxWidth = isDesktop ? desktopMaxCardWidth : maxCardWidth;
    final extent = isDesktop ? desktopCardExtent : cardExtent;
    final defaultPadding = isDesktop
        ? const EdgeInsets.all(12)
        : const EdgeInsets.fromLTRB(20, 12, 20, 32);
    final crossSpacing = isDesktop ? 12.0 : 14.0;
    final mainSpacing = isDesktop ? 12.0 : 14.0;

    return AppResponsiveGrid(
      key: gridKey,
      padding: padding ?? defaultPadding,
      minItemWidth: minWidth,
      maxItemWidth: maxWidth,
      maxColumns: maxColumns,
      crossAxisSpacing: crossSpacing,
      mainAxisSpacing: mainSpacing,
      itemExtent: extent,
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
    final isDesktop = AppUiTokens.usesDesktopLayout(context);
    final cardPadding = EdgeInsets.all(isDesktop ? 10 : 16);

    return Card(
      key: cardKey,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: cardPadding,
          child: isDesktop
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                              fontWeight: FontWeight.w700,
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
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
