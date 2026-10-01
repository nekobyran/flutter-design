import 'package:flutter/material.dart';

/// Resolves how many equal-width columns fit inside an available width.
///
/// This is a pure function so the layout rule can be unit-tested without
/// pumping a widget tree. Column count is driven by the *available* width, not
/// the raw window width: a shell that expands or collapses its side navigation
/// changes the usable width without changing the window size, and a grid built
/// from `MediaQuery` would keep a stale column count.
///
/// The rule is bidirectional clamping:
///
/// 1. Fit as many columns as possible while every column stays at or above
///    [minItemWidth].
/// 2. If that leaves columns wider than [maxItemWidth], add columns until
///    either the cap is satisfied or [maxColumns] is reached.
///
/// Step 1 alone produces oversized cards on wide screens; step 2 alone
/// overflows narrow ones. Together they keep card width inside
/// `[minItemWidth, maxItemWidth]` whenever the column cap allows it.
int resolveAdaptiveColumnCount({
  required double availableWidth,
  double minItemWidth = 280,
  double maxItemWidth = 340,
  double spacing = 14,
  int minColumns = 1,
  int maxColumns = 8,
}) {
  assert(minColumns >= 1, 'minColumns must be at least 1');
  assert(maxColumns >= minColumns, 'maxColumns must not be below minColumns');
  assert(minItemWidth > 0, 'minItemWidth must be positive');
  assert(
    maxItemWidth >= minItemWidth,
    'maxItemWidth must not be below minItemWidth',
  );

  if (availableWidth <= 0 || !availableWidth.isFinite) {
    return minColumns;
  }

  var columns = ((availableWidth + spacing) / (minItemWidth + spacing)).floor();
  if (columns < minColumns) columns = minColumns;

  while (columns < maxColumns) {
    final itemWidth = (availableWidth - spacing * (columns - 1)) / columns;
    if (itemWidth <= maxItemWidth) break;
    columns++;
  }

  if (columns > maxColumns) columns = maxColumns;
  return columns;
}

/// Resolves the item width produced by [columns] columns of [availableWidth].
double resolveAdaptiveItemWidth({
  required double availableWidth,
  required int columns,
  double spacing = 14,
}) {
  if (columns <= 0) return 0;
  final total = availableWidth - spacing * (columns - 1);
  if (total <= 0) return 0;
  return total / columns;
}

/// A grid that picks its own column count from the width it is actually given.
///
/// Wrap this in shells whose side navigation can expand or collapse: because
/// the count comes from a [LayoutBuilder], collapsing the navigation adds a
/// column immediately instead of waiting for the window itself to resize.
class AppResponsiveGrid extends StatelessWidget {
  const AppResponsiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.minItemWidth = 280,
    this.maxItemWidth = 340,
    this.minColumns = 1,
    this.maxColumns = 8,
    this.crossAxisSpacing = 14,
    this.mainAxisSpacing = 14,
    this.padding = EdgeInsets.zero,
    this.itemExtent = 184,
    this.scrollPhysics,
    this.controller,
    this.shrinkWrap = false,
  });

  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;

  /// Smallest card width that still reads well. Drives the initial column fit.
  final double minItemWidth;

  /// Widest a card may grow before another column is added.
  final double maxItemWidth;

  final int minColumns;

  /// Hard ceiling so ultra-wide windows do not produce an unreadable strip
  /// of dozens of columns.
  final int maxColumns;

  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final EdgeInsets padding;

  /// Fixed row height. A fixed extent beats `childAspectRatio` here because
  /// catalog cards wrap their description to a variable number of lines.
  final double itemExtent;

  final ScrollPhysics? scrollPhysics;
  final ScrollController? controller;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = resolveAdaptiveColumnCount(
          availableWidth: constraints.maxWidth - padding.horizontal,
          minItemWidth: minItemWidth,
          maxItemWidth: maxItemWidth,
          spacing: crossAxisSpacing,
          minColumns: minColumns,
          maxColumns: maxColumns,
        );
        return GridView.builder(
          padding: padding,
          controller: controller,
          shrinkWrap: shrinkWrap,
          physics: scrollPhysics,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: crossAxisSpacing,
            mainAxisSpacing: mainAxisSpacing,
            mainAxisExtent: itemExtent,
          ),
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}
