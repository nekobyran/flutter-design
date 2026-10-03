import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';

/// Resolves how many equal-width columns fit inside an available width.
///
/// This is a pure function so the layout rule can be unit-tested without
/// pumping a widget tree. Column count is driven by the *available* width, not
/// the raw window width: a shell that expands or collapses its side navigation
/// changes the usable width without changing the window size, and a grid built
/// from `MediaQuery` would keep a stale column count.
///
/// Call this only when there is no previous column count to stay near; a live
/// layout should call [resolveAdaptiveColumnCountFrom] so the count is sticky.
///
/// The rule is a closed-form fit, not a search:
///
/// 1. Solve `width = (availableWidth - spacing * (columns - 1)) / columns` for
///    the largest `columns` whose item width still clears [minItemWidth]. That
///    is the widest set of columns that does not crowd the cards.
/// 2. If that set leaves items above [maxItemWidth], step up one column at a
///    time until the items fit.
///
/// Both bounds are enforced *before* the [maxColumns] ceiling is applied, and
/// the ceiling is applied last. Capping first would let a wide window keep
/// pre-cap oversized items whenever the cap is the binding constraint; folding
/// the ceiling in at the end is what keeps items inside the band on
/// ultra-wide displays.
int resolveAdaptiveColumnCount({
  required double availableWidth,
  double minItemWidth = 260,
  double maxItemWidth = 320,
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

  while (columns < maxColumns &&
      resolveAdaptiveItemWidth(
            availableWidth: availableWidth,
            columns: columns,
            spacing: spacing,
          ) >
          maxItemWidth) {
    columns++;
  }

  if (columns < minColumns) columns = minColumns;
  if (columns > maxColumns) columns = maxColumns;
  return columns;
}

/// Resolves the column count while staying near [previousColumns].
///
/// A width-to-column map is a step function, so a naive re-solve flips the
/// count on a single logical pixel at every boundary. While a user drags a
/// window edge, that reads as the grid flickering back and forth. The fix is
/// hysteresis: widening and narrowing use *different* thresholds, leaving a
/// dead band of `hysteresis` **window pixels** where the current count is kept.
///
/// Both thresholds are centred on [resolveAdaptiveSwitchWidth], so the dead
/// band is the same size at every column count. Measuring it in *item* pixels
/// instead multiplies it by the column count in window terms: a 24 px item
/// band is a 96 px band between two and three columns but a 192 px band between
/// four and five. The grid then refuses to give up a low count long after its
/// cards have been squeezed below [minItemWidth].
///
/// The result converges to the correct count in a single call, so a fast drag
/// lands on the final layout immediately instead of stepping one column per
/// frame. The dead band, not a step limit, is what suppresses the flicker.
int resolveAdaptiveColumnCountFrom({
  required double availableWidth,
  required int previousColumns,
  double minItemWidth = 260,
  double maxItemWidth = 320,
  double hysteresis = 48,
  double spacing = 14,
  int minColumns = 1,
  int maxColumns = 8,
}) {
  assert(hysteresis >= 0, 'hysteresis must not be negative');

  final floor = minColumns < 1 ? 1 : minColumns;
  var columns = previousColumns.clamp(floor, maxColumns);
  if (availableWidth <= 0 || !availableWidth.isFinite) {
    return columns;
  }

  final deadBand = hysteresis / 2;

  // Grow while the current count leaves the items decisively too wide.
  while (columns < maxColumns &&
      availableWidth >
          resolveAdaptiveSwitchWidth(
                columns: columns,
                minItemWidth: minItemWidth,
                maxItemWidth: maxItemWidth,
                spacing: spacing,
              ) +
              deadBand) {
    columns++;
  }

  // Shrink while the count is already past the point where the next one down
  // would be the closer fit. Both loops measure the same window-pixel
  // threshold, so the band between them is exactly `hysteresis` wide.
  while (columns > floor &&
      availableWidth <
          resolveAdaptiveSwitchWidth(
                columns: columns - 1,
                minItemWidth: minItemWidth,
                maxItemWidth: maxItemWidth,
                spacing: spacing,
              ) -
              deadBand) {
    columns--;
  }

  return columns;
}

/// The window width at which [columns] and `columns + 1` are equally far
/// outside the `minItemWidth`..`maxItemWidth` band.
///
/// The per-count windows of a 260-320 band do not tile. Three columns need
/// `3 * 260 + 2 * spacing` to stay at or above [minItemWidth], while two
/// columns only pass [maxItemWidth] below `2 * 320 + spacing`. Between those
/// two widths *neither* count sits inside the band, so the switch has to land
/// somewhere in the gap. Solving for the width where both counts miss the band
/// by the same amount puts it in the middle, which is the only placement that
/// does not systematically favour one side.
///
/// Switching at the [maxItemWidth] crossing instead (the obvious rule) holds
/// three columns until the cards are already down to about 200 px, which is
/// exactly the "it will not drop to two columns" complaint.
double resolveAdaptiveSwitchWidth({
  required int columns,
  double minItemWidth = 260,
  double maxItemWidth = 320,
  double spacing = 14,
}) {
  if (columns < 1) return 0;

  // One column is a page-wide card, which is never the right catalog layout,
  // so the first boundary stays at the greedy crossing. Without this the
  // balanced point would collapse a phone-sized viewport to a single column.
  if (columns == 1) return maxItemWidth;

  final n = columns;
  final balanced =
      (n * (n + 1) * (minItemWidth + maxItemWidth) +
          spacing * (2 * n * n - 1)) /
      (2 * n + 1);

  // Never switch before the greedy crossing: that would drop a column while
  // the wider layout still fits, trading a squeeze for an overflow.
  final greedy = maxItemWidth * n + spacing * (n - 1);
  return balanced < greedy ? greedy : balanced;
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

/// The layout [AppResponsiveGrid] settled on for the width it was given.
///
/// [columns] is the column count after hysteresis, so it can differ from a
/// fresh [resolveAdaptiveColumnCount] call: inside the dead band the grid keeps
/// the count it already had. Consumers that want to show or react to "how many
/// cards per row" must read this rather than re-resolving, otherwise they
/// re-implement the sticky rule and can disagree with what is on screen.
typedef AppResponsiveGridLayout = ({int columns, double itemWidth});

/// Wraps the grid after its layout is known, for consumers that need to render
/// something around or above it based on the resolved column count.
typedef AppResponsiveGridLayoutBuilder =
    Widget Function(
      BuildContext context,
      AppResponsiveGridLayout layout,
      Widget grid,
    );

/// A grid that picks its own column count from the width it is actually given.
///
/// Wrap this in shells whose side navigation can expand or collapse: because
/// the count comes from a [LayoutBuilder], collapsing the navigation adds a
/// column immediately instead of waiting for the window itself to resize.
///
/// When the column count changes the cards animate into their new slots rather
/// than jumping. That reflow is built as a paint-time translation per item
/// instead of a `SliverAnimatedGrid`:
///
/// * The scroll geometry must switch to the new column count on the *first*
///   frame. A `SliverAnimatedGrid` would keep the old delegate while it runs
///   its own insertion/removal animation, which makes the scroll extent and the
///   hit-test geometry lag the visible layout during a window resize.
/// * Every card here already exists before and after a reflow, so nothing is
///   ever inserted or removed; the animation is purely a position change.
///
/// Each item is therefore laid out at its final slot immediately while its
/// paint offset is interpolated from the previous slot. The result is a smooth
/// rearrangement that never reports a stale extent to the scroll view.
class AppResponsiveGrid extends StatefulWidget {
  const AppResponsiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.layoutBuilder,
    this.minItemWidth = 260,
    this.maxItemWidth = 320,
    this.hysteresis = 48,
    this.minColumns = 1,
    this.maxColumns = 8,
    this.crossAxisSpacing = 14,
    this.mainAxisSpacing = 14,
    this.padding = EdgeInsets.zero,
    this.itemExtent = 184,
    this.scrollPhysics,
    this.controller,
    this.shrinkWrap = false,
    this.reflowDuration = AppMotionTokens.gridReflowDuration,
  });

  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;

  /// Receives the resolved [AppResponsiveGridLayout] and the built grid, so a
  /// caller can render a readout, toolbar, or alternate chrome that matches the
  /// column count actually on screen.
  final AppResponsiveGridLayoutBuilder? layoutBuilder;

  /// Smallest card width that still reads well. Drives the initial column fit.
  final double minItemWidth;

  /// Widest a card may grow before another column is added.
  final double maxItemWidth;

  /// Width of the dead band, in **window pixels**, that a column change has to
  /// cross before it is applied. Adding a column needs the width to pass
  /// `hysteresis / 2` above the switch point; removing one needs it to fall
  /// `hysteresis / 2` below. Without the band, dragging a window edge across a
  /// boundary makes the whole grid flicker between two counts on alternating
  /// pixels.
  ///
  /// The band is deliberately measured in window pixels rather than item
  /// pixels: an item-space band grows with the column count, which is what made
  /// the grid cling to a low count while its cards were already too narrow.
  final double hysteresis;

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

  /// How long a card takes to slide from its previous slot to its new one.
  /// Defaults to [AppMotionTokens.gridReflowDuration] and the curve comes from
  /// [AppMotionTokens.gridReflow], so the grid cannot drift from the rest of
  /// the motion system.
  /// Set to [Duration.zero] to disable the reflow animation.
  final Duration reflowDuration;

  @override
  State<AppResponsiveGrid> createState() => _AppResponsiveGridState();
}

class _AppResponsiveGridState extends State<AppResponsiveGrid>
    with SingleTickerProviderStateMixin {
  /// Drives every card's move from its previous slot to its current one.
  late final AnimationController _reflow = AnimationController(
    vsync: this,
    duration: widget.reflowDuration,
  );

  /// The layout the cards are currently animating *away from*.
  AppResponsiveGridLayout? _activeFrom;

  /// The layout the cards are settled on (or animating toward).
  AppResponsiveGridLayout? _activeTo;

  @override
  void didUpdateWidget(AppResponsiveGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reflowDuration != widget.reflowDuration) {
      _reflow.duration = widget.reflowDuration;
    }
  }

  @override
  void dispose() {
    _reflow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - widget.padding.horizontal;

        // The settled layout is the anchor: the next count is resolved *from*
        // it, never from scratch. That is what turns a step function into a
        // sticky one and stops a dragged window edge from flickering.
        final settled = _activeTo;
        final columns = settled == null
            ? resolveAdaptiveColumnCount(
                availableWidth: availableWidth,
                minItemWidth: widget.minItemWidth,
                maxItemWidth: widget.maxItemWidth,
                spacing: widget.crossAxisSpacing,
                minColumns: widget.minColumns,
                maxColumns: widget.maxColumns,
              )
            : resolveAdaptiveColumnCountFrom(
                availableWidth: availableWidth,
                previousColumns: settled.columns,
                minItemWidth: widget.minItemWidth,
                maxItemWidth: widget.maxItemWidth,
                hysteresis: widget.hysteresis,
                spacing: widget.crossAxisSpacing,
                minColumns: widget.minColumns,
                maxColumns: widget.maxColumns,
              );

        final itemWidth = resolveAdaptiveItemWidth(
          availableWidth: availableWidth,
          columns: columns,
          spacing: widget.crossAxisSpacing,
        );
        final AppResponsiveGridLayout layout = (
          columns: columns,
          itemWidth: itemWidth,
        );

        if (settled == null) {
          _activeTo = layout;
        } else if (settled.columns != columns) {
          // Rearranged. Start from wherever the cards are painted right now,
          // which may be a partially finished slide -- anchoring on `settled`
          // instead would snap the cards back before sliding them forward.
          _activeFrom = _currentLayout();
          _activeTo = layout;
          if (widget.reflowDuration > Duration.zero &&
              !_disableReflow(context)) {
            _reflow.forward(from: 0);
          } else {
            _activeFrom = null;
            _reflow.value = 1;
          }
        } else {
          // Same column count: the width still follows the window, so refresh
          // the target without disturbing a slide already in flight.
          _activeTo = layout;
        }

        final grid = GridView.builder(
          padding: widget.padding,
          controller: widget.controller,
          shrinkWrap: widget.shrinkWrap,
          physics: widget.scrollPhysics,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: widget.crossAxisSpacing,
            mainAxisSpacing: widget.mainAxisSpacing,
            mainAxisExtent: widget.itemExtent,
          ),
          itemCount: widget.itemCount,
          itemBuilder: (context, index) => _buildItem(context, index, layout),
        );

        final layoutBuilder = widget.layoutBuilder;
        if (layoutBuilder == null) return grid;
        return layoutBuilder(context, layout, grid);
      },
    );
  }

  /// The layout the cards are painted at right now.
  ///
  /// Mid-slide this is the interpolated width, so a re-target starts from the
  /// visible state instead of jumping back to the previous settled slot.
  AppResponsiveGridLayout _currentLayout() {
    final from = _activeFrom;
    final to = _activeTo;
    if (from == null || to == null || _reflow.isCompleted) {
      return to ?? (columns: widget.minColumns, itemWidth: 0);
    }
    final t = AppMotionTokens.gridReflow.curve.transform(_reflow.value);
    return (
      columns: to.columns,
      itemWidth: from.itemWidth + (to.itemWidth - from.itemWidth) * t,
    );
  }

  bool _disableReflow(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  Widget _buildItem(
    BuildContext context,
    int index,
    AppResponsiveGridLayout layout,
  ) {
    final child = widget.itemBuilder(context, index);
    if (child == null) return const SizedBox.shrink();

    final from = _activeFrom;
    if (from == null || _reflow.isCompleted) return child;

    return AnimatedBuilder(
      animation: _reflow,
      child: child,
      builder: (context, child) => _ReflowingItem(
        from: from,
        to: layout,
        index: index,
        extent: widget.itemExtent,
        crossAxisSpacing: widget.crossAxisSpacing,
        mainAxisSpacing: widget.mainAxisSpacing,
        progress: AppMotionTokens.gridReflow.curve.transform(_reflow.value),
        child: child!,
      ),
    );
  }
}

/// Paints one card at an interpolated slot while the grid reflows.
///
/// The item is laid out at its *final* slot size so the scroll extent is never
/// stale, and the reflow is a pure paint-time transform. Two things are
/// interpolated, not one:
///
/// * the slot origin, so the card travels to its new cell;
/// * the card width, so it grows or shrinks with the column count instead of
///   snapping to the new size on the first frame.
///
/// Interpolating only the origin made a 2-to-4 column change look like a flash
/// followed by a slide: the card was already 273 px wide while it was still
/// travelling out of a 446 px cell.
class _ReflowingItem extends StatelessWidget {
  const _ReflowingItem({
    required this.from,
    required this.to,
    required this.index,
    required this.extent,
    required this.crossAxisSpacing,
    required this.mainAxisSpacing,
    required this.progress,
    required this.child,
  });

  final AppResponsiveGridLayout from;
  final AppResponsiveGridLayout to;
  final int index;
  final double extent;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final double progress;
  final Widget child;

  /// Slot origin for [index] inside a layout given by [layout].
  Offset _slotOf(AppResponsiveGridLayout layout) {
    final columns = layout.columns;
    final column = index % columns;
    final row = index ~/ columns;
    final dx = column * (layout.itemWidth + crossAxisSpacing);
    final dy = row * (extent + mainAxisSpacing);
    return Offset(dx, dy);
  }

  @override
  Widget build(BuildContext context) {
    final start = _slotOf(from);
    final end = _slotOf(to);
    final offset = Offset.lerp(start, end, progress)!;
    final width = from.itemWidth + (to.itemWidth - from.itemWidth) * progress;

    // The child already occupies its *final* cell, whose width differs from the
    // interpolated one while the reflow runs. `SizedBox` alone is not enough:
    // the cell's own constraints clamp an interpolated width that is wider than
    // the final cell, which made a widening grid snap instead of animate.
    // `OverflowBox` hands the child the exact interpolated size and paints it
    // centred, so it can overflow the cell for the duration of the slide.
    final sized = width == to.itemWidth
        ? child
        : OverflowBox(
            alignment: Alignment.center,
            minWidth: width,
            maxWidth: width,
            minHeight: extent,
            maxHeight: extent,
            child: child,
          );

    if (offset == end) return sized;
    return Transform.translate(offset: offset - end, child: sized);
  }
}
