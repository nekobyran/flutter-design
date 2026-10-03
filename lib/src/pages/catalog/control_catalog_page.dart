import 'package:flutter/material.dart';

import '../../shared/widgets/app_page_header.dart';
import '../../shared/widgets/app_responsive_grid.dart';
import 'control_catalog.dart';
import 'control_test_page.dart';

class ControlCatalogPage extends StatelessWidget {
  const ControlCatalogPage({super.key});

  /// Card width band for the catalog grid.
  ///
  /// The shell sidebar is 224 wide expanded and 60 wide icon-only, so one
  /// window size produces two very different usable widths. A MediaQuery
  /// orientation split ignored that and jumped between 4 and 2 columns.
  ///
  /// The band is 260..320 because that is the measured card width the catalog
  /// already looked right at: a 1049-wide window lands on 2 columns of 446 px
  /// *before* the sidebar is subtracted, and the reference frames that read
  /// best sat near 277 px per card. Below 260 the description column wraps to
  /// unreadable stubs; above 320 the card turns into a long empty strip.
  static const double minCardWidth = 260;
  static const double maxCardWidth = 320;
  static const int maxColumns = 8;
  static const double cardExtent = 184;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppPageHeader(
          title: '控件',
          subtitle: '点击卡片进入独立测试页面；“自有”标签表示 Flutter Design 自有封装控件。',
        ),
        Expanded(
          child: AppResponsiveGrid(
            key: const ValueKey('control-catalog-grid'),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            minItemWidth: minCardWidth,
            maxItemWidth: maxCardWidth,
            maxColumns: maxColumns,
            itemExtent: cardExtent,
            itemCount: controlCatalog.length,
            itemBuilder: (context, index) {
              final definition = controlCatalog[index];
              return _ControlCatalogCard(definition: definition);
            },
          ),
        ),
      ],
    );
  }
}

class _ControlCatalogCard extends StatelessWidget {
  const _ControlCatalogCard({required this.definition});

  final ControlDefinition definition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      key: ValueKey('control-card-${definition.id}'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (context) => ControlTestPage(definition: definition),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(definition.icon, color: colors.primary),
                  const Spacer(),
                  if (definition.owned) const _OwnedBadge(),
                ],
              ),
              const Spacer(),
              Text(
                definition.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                definition.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('进入测试', style: theme.textTheme.labelLarge),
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

class _OwnedBadge extends StatelessWidget {
  const _OwnedBadge();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Flutter Design 自有控件',
      child: Container(
        key: const ValueKey('owned-control-badge'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.tertiary,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '自有',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.onTertiary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
