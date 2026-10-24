import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';
import '../../theme/app_ui_tokens.dart';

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
@immutable
class AppResponsiveGridItemSizing {
  const AppResponsiveGridItemSizing({
    this.minWidth = 180,
    this.preferredWidth = 260,
    this.maxWidth = 520,
    this.height,
    this.aspectRatio,
    this.flex = 1,
  }) : assert(minWidth > 0),
       assert(preferredWidth >= minWidth && maxWidth >= preferredWidth),
       assert(flex > 0),
       assert(height == null || height > 0),
       assert(aspectRatio == null || aspectRatio > 0);

  final double minWidth;
  final double preferredWidth;
  final double maxWidth;
  final double? height;
  final double? aspectRatio;

  /// Relative share of width added or removed while fitting a row.
  final double flex;
}

typedef AppResponsiveGridItemSizingBuilder =
    AppResponsiveGridItemSizing Function(BuildContext context, int index);

@immutable
class AppResponsiveGridLayout {
  const AppResponsiveGridLayout({
    required this.columns,
    required this.itemWidth,
    required this.itemRects,
    required this.rowStarts,
    required this.scrollExtent,
  });

  /// Maximum number of cards in a row; uniform grids use their sticky count.
  final int columns;

  /// Width of the first card. For mixed cards read [itemRects] instead.
  final double itemWidth;

  /// Actual card bounds relative to the grid's inner content area.
  final List<Rect> itemRects;
  final List<int> rowStarts;
  final double scrollExtent;
}

typedef AppResponsiveGridLayoutBuilder =
    Widget Function(
      BuildContext context,
      AppResponsiveGridLayout layout,
      Widget grid,
    );

/// Platform-resolved catalog density for [AppResponsiveGrid].
///
/// Desktop keeps the same column band as the touch layout but shortens the
/// card extent and the gaps, so a catalog reads like a compact IDE list instead
/// of a grid of empty tiles. [of] follows [AppUiTokens.usesDesktopLayout], so
/// desktop Web is included and touch Web or native touch keeps [standard].
///
/// Explicit [AppResponsiveGrid] arguments always win over the preset.
@immutable
class AppResponsiveGridDensity {
  const AppResponsiveGridDensity({
    required this.minItemWidth,
    required this.maxItemWidth,
    required this.itemExtent,
    required this.crossAxisSpacing,
    required this.mainAxisSpacing,
    required this.padding,
    this.maxColumns = 8,
  });

  static const double standardMinItemWidth = 260;
  static const double standardMaxItemWidth = 320;
  static const double standardItemExtent = 240;
  static const double standardSpacing = 14;
  static const EdgeInsets standardPadding = EdgeInsets.fromLTRB(20, 12, 20, 32);

  static const double desktopMinItemWidth = 240;
  static const double desktopMaxItemWidth = 320;
  static const double desktopItemExtent = 128;
  static const double desktopSpacing = 12;
  static const EdgeInsets desktopPadding = EdgeInsets.all(16);

  static const AppResponsiveGridDensity standard = AppResponsiveGridDensity(
    minItemWidth: standardMinItemWidth,
    maxItemWidth: standardMaxItemWidth,
    itemExtent: standardItemExtent,
    crossAxisSpacing: standardSpacing,
    mainAxisSpacing: standardSpacing,
    padding: standardPadding,
  );

  static const AppResponsiveGridDensity desktop = AppResponsiveGridDensity(
    minItemWidth: desktopMinItemWidth,
    maxItemWidth: desktopMaxItemWidth,
    itemExtent: desktopItemExtent,
    crossAxisSpacing: desktopSpacing,
    mainAxisSpacing: desktopSpacing,
    padding: desktopPadding,
  );

  /// Resolves the density for the platform of the current theme.
  static AppResponsiveGridDensity of(BuildContext context) =>
      AppUiTokens.usesDesktopLayout(context) ? desktop : standard;

  final double minItemWidth;
  final double maxItemWidth;
  final double itemExtent;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final EdgeInsets padding;
  final int maxColumns;
}

/// Fits uniform cards or cards with individual size constraints to the actual
/// content width. Widgets remain lazy; a reflow keeps the same item subtree.
class AppResponsiveGrid extends StatefulWidget {
  const AppResponsiveGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.itemSizingBuilder,
    this.layoutBuilder,
    this.density,
    this.minItemWidth,
    this.maxItemWidth,
    this.hysteresis = 48,
    this.minColumns = 1,
    this.maxColumns,
    this.crossAxisSpacing,
    this.mainAxisSpacing,
    this.padding,
    this.itemExtent,
    this.scaleWithText = false,
    this.scrollPhysics,
    this.controller,
    this.shrinkWrap = false,
    this.reflowDuration = AppMotionTokens.gridReflowDuration,
  });

  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;
  final AppResponsiveGridItemSizingBuilder? itemSizingBuilder;
  final AppResponsiveGridLayoutBuilder? layoutBuilder;

  /// Optional platform-resolved catalog density. Unset layout arguments take
  /// their value from this preset; explicit arguments still win.
  final AppResponsiveGridDensity? density;

  /// Explicit item bounds. Leave null to use [density], or the built-in
  /// touch defaults when no density is supplied.
  ///
  /// A caller that sets a bound keeps it on every platform; the desktop preset
  /// only supplies values for the arguments left unset.
  final double? minItemWidth;
  final double? maxItemWidth;
  final double hysteresis;
  final int minColumns;
  final int? maxColumns;
  final double? crossAxisSpacing;
  final double? mainAxisSpacing;

  /// Outer grid padding. Leave null to use [density], or no padding.
  final EdgeInsets? padding;

  /// Explicit card height for uniform grids, in logical dp. Leave null to use
  /// [density]; explicit heights are never resized by the desktop preset.
  final double? itemExtent;

  /// Scale card width constraints and explicit heights with the effective body
  /// text size. Leave this off for image-only grids. Display DPI is already
  /// handled by Flutter's logical coordinates and is never applied here.
  final bool scaleWithText;
  final ScrollPhysics? scrollPhysics;
  final ScrollController? controller;
  final bool shrinkWrap;
  final Duration reflowDuration;

  @override
  State<AppResponsiveGrid> createState() => _AppResponsiveGridState();
}

class _AppResponsiveGridState extends State<AppResponsiveGrid>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reflow = AnimationController(
    vsync: this,
    duration: widget.reflowDuration,
  );
  AppResponsiveGridLayout? _from;
  AppResponsiveGridLayout? _to;
  List<AppResponsiveGridItemSizing>? _sizing;
  double? _textScale;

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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final density = widget.density;
      final padding = widget.padding ?? density?.padding ?? EdgeInsets.zero;
      final width = math.max(0.0, constraints.maxWidth - padding.horizontal);
      final minItemWidth = widget.minItemWidth ?? density?.minItemWidth ?? 260;
      final maxItemWidth = widget.maxItemWidth ?? density?.maxItemWidth ?? 320;
      final crossAxisSpacing =
          widget.crossAxisSpacing ?? density?.crossAxisSpacing ?? 14;
      final mainAxisSpacing =
          widget.mainAxisSpacing ?? density?.mainAxisSpacing ?? 14;
      final bodySize = Theme.of(context).textTheme.bodyMedium!.fontSize!;
      final textScale = widget.scaleWithText
          ? math.max(
              1.0,
              MediaQuery.textScalerOf(context).scale(bodySize) / bodySize,
            )
          : 1.0;
      final itemExtent =
          (widget.itemExtent ?? density?.itemExtent ?? 184) * textScale;
      final maxColumns = widget.maxColumns ?? density?.maxColumns ?? 8;
      final sizes = widget.itemSizingBuilder == null
          ? null
          : [
              for (var i = 0; i < widget.itemCount; i++)
                _scaleSizing(widget.itemSizingBuilder!(context, i), textScale),
            ];
      final previous = _to;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final columns = sizes == null
          ? previous == null || _sizing != null
                ? resolveAdaptiveColumnCount(
                    availableWidth: width,
                    minItemWidth: minItemWidth * textScale,
                    maxItemWidth: maxItemWidth * textScale,
                    spacing: crossAxisSpacing,
                    minColumns: widget.minColumns,
                    maxColumns: maxColumns,
                  )
                : resolveAdaptiveColumnCountFrom(
                    availableWidth: width,
                    previousColumns: previous.columns,
                    minItemWidth: minItemWidth * textScale,
                    maxItemWidth: maxItemWidth * textScale,
                    hysteresis: widget.hysteresis,
                    spacing: crossAxisSpacing,
                    minColumns: widget.minColumns,
                    maxColumns: maxColumns,
                  )
          : 1;
      final layout = sizes == null
          ? _uniformLayout(
              width,
              columns,
              rtl,
              itemExtent,
              crossAxisSpacing,
              mainAxisSpacing,
            )
          : _sizedLayout(
              width,
              sizes,
              rtl,
              itemExtent,
              crossAxisSpacing,
              mainAxisSpacing,
              maxColumns,
            );
      final rearranged =
          previous != null &&
          (previous.columns != layout.columns ||
              !_sameInts(previous.rowStarts, layout.rowStarts) ||
              !_sameSizing(_sizing, sizes));
      if (_textScale != null && _textScale != textScale) {
        // New glyph sizes cannot fit in the preceding frame's smaller cards.
        // Apply text preference changes atomically; ordinary window reflow
        // continues to animate positions and dimensions.
        _from = null;
        _to = layout;
        _reflow.value = 1;
      } else if (rearranged) {
        _from = _visibleLayout();
        _to = layout;
        if (widget.reflowDuration > Duration.zero &&
            !MediaQuery.disableAnimationsOf(context)) {
          _reflow.forward(from: 0);
        } else {
          _from = null;
          _reflow.value = 1;
        }
      } else {
        _to = layout;
      }
      _sizing = sizes;
      _textScale = textScale;
      final grid = GridView.builder(
        padding: padding,
        controller: widget.controller,
        shrinkWrap: widget.shrinkWrap,
        physics: widget.scrollPhysics,
        gridDelegate: sizes == null
            ? SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: crossAxisSpacing,
                mainAxisSpacing: mainAxisSpacing,
                mainAxisExtent: itemExtent,
              )
            : _SizedGridDelegate(layout),
        itemCount: widget.itemCount,
        itemBuilder: (context, index) => AnimatedBuilder(
          animation: _reflow,
          child: widget.itemBuilder(context, index) ?? const SizedBox.shrink(),
          builder: (context, child) {
            final target = layout.itemRects[index];
            final origin = _from;
            final start = origin != null && index < origin.itemRects.length
                ? origin.itemRects[index]
                : target;
            final rect = _reflow.isCompleted || origin == null
                ? target
                : Rect.lerp(
                    start,
                    target,
                    AppMotionTokens.gridReflow.curve.transform(_reflow.value),
                  )!;
            return Transform.translate(
              offset: rect.topLeft - target.topLeft,
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: rect.width,
                maxWidth: rect.width,
                minHeight: rect.height,
                maxHeight: rect.height,
                child: child,
              ),
            );
          },
        ),
      );
      return widget.layoutBuilder?.call(context, layout, grid) ?? grid;
    },
  );

  AppResponsiveGridLayout _uniformLayout(
    double width,
    int columns,
    bool rtl,
    double itemExtent,
    double crossAxisSpacing,
    double mainAxisSpacing,
  ) {
    final itemWidth = resolveAdaptiveItemWidth(
      availableWidth: width,
      columns: columns,
      spacing: crossAxisSpacing,
    );
    final rects = [
      for (var i = 0; i < widget.itemCount; i++)
        Rect.fromLTWH(
          rtl
              ? width -
                    itemWidth -
                    (i % columns) * (itemWidth + crossAxisSpacing)
              : (i % columns) * (itemWidth + crossAxisSpacing),
          (i ~/ columns) * (itemExtent + mainAxisSpacing),
          itemWidth,
          itemExtent,
        ),
    ];
    return AppResponsiveGridLayout(
      columns: columns,
      itemWidth: itemWidth,
      itemRects: rects,
      rowStarts: [for (var i = 0; i < widget.itemCount; i += columns) i],
      scrollExtent: rects.isEmpty ? 0 : rects.last.bottom,
    );
  }

  AppResponsiveGridLayout _sizedLayout(
    double width,
    List<AppResponsiveGridItemSizing> sizes,
    bool rtl,
    double itemExtent,
    double crossAxisSpacing,
    double mainAxisSpacing,
    int maxColumns,
  ) {
    final rects = <Rect>[];
    final starts = <int>[];
    var y = 0.0;
    var maxCount = 1;
    for (var start = 0; start < sizes.length;) {
      var count = 1;
      var bestScore = double.infinity;
      var selectedWidths = <double>[];
      for (var n = 1; n <= maxColumns && start + n <= sizes.length; n++) {
        final row = sizes.sublist(start, start + n);
        final space = math.max(0.0, width - crossAxisSpacing * (n - 1));
        final minTotal = row.fold(
          0.0,
          (sum, item) => sum + math.min(item.minWidth, width),
        );
        if (n > 1 && minTotal > space) break;
        final widths = _fitRow(row, space, width);
        var score = 0.0;
        for (var i = 0; i < n; i++) {
          final preferred = math.min(row[i].preferredWidth, width);
          score += preferred == 0
              ? 0
              : (widths[i] - preferred).abs() / preferred;
        }
        final used = widths.fold(0.0, (sum, value) => sum + value);
        score = score / n + (width == 0 ? 0 : (space - used) / width);
        if (score < bestScore) {
          bestScore = score;
          count = n;
          selectedWidths = widths;
        }
      }
      starts.add(start);
      maxCount = math.max(maxCount, count);
      var x = 0.0;
      var rowHeight = 0.0;
      for (var i = 0; i < count; i++) {
        final spec = sizes[start + i];
        final cardWidth = selectedWidths[i];
        final cardHeight =
            spec.height ??
            (spec.aspectRatio == null
                ? itemExtent
                : cardWidth / spec.aspectRatio!);
        rects.add(
          Rect.fromLTWH(
            rtl ? width - x - cardWidth : x,
            y,
            cardWidth,
            cardHeight,
          ),
        );
        x += cardWidth + crossAxisSpacing;
        rowHeight = math.max(rowHeight, cardHeight);
      }
      y += rowHeight + mainAxisSpacing;
      start += count;
    }
    return AppResponsiveGridLayout(
      columns: maxCount,
      itemWidth: rects.isEmpty ? 0 : rects.first.width,
      itemRects: rects,
      rowStarts: starts,
      scrollExtent: rects.isEmpty ? 0 : y - mainAxisSpacing,
    );
  }

  // Bounded weighted water filling: a pass either reaches the requested width
  // or saturates at least one card. At most row.length + 1 passes are needed.
  List<double> _fitRow(
    List<AppResponsiveGridItemSizing> row,
    double space,
    double viewport,
  ) {
    final mins = [for (final item in row) math.min(item.minWidth, viewport)];
    final maxs = [for (final item in row) math.min(item.maxWidth, viewport)];
    final widths = [
      for (var i = 0; i < row.length; i++)
        math
            .min(row[i].preferredWidth, viewport)
            .clamp(mins[i], maxs[i])
            .toDouble(),
    ];
    for (var pass = 0; pass <= row.length; pass++) {
      final delta = space - widths.fold(0.0, (sum, value) => sum + value);
      if (delta.abs() < .0001) break;
      final active = [
        for (var i = 0; i < row.length; i++)
          if (delta > 0 ? widths[i] < maxs[i] : widths[i] > mins[i]) i,
      ];
      if (active.isEmpty) break;
      final totalFlex = active.fold(0.0, (sum, i) => sum + row[i].flex);
      for (final i in active) {
        widths[i] = (widths[i] + delta * row[i].flex / totalFlex)
            .clamp(mins[i], maxs[i])
            .toDouble();
      }
    }
    return widths;
  }

  AppResponsiveGridLayout _visibleLayout() {
    final to = _to!;
    final from = _from;
    if (from == null || _reflow.isCompleted) return to;
    final t = AppMotionTokens.gridReflow.curve.transform(_reflow.value);
    final rects = [
      for (var i = 0; i < to.itemRects.length; i++)
        i < from.itemRects.length
            ? Rect.lerp(from.itemRects[i], to.itemRects[i], t)!
            : to.itemRects[i],
    ];
    return AppResponsiveGridLayout(
      columns: to.columns,
      itemWidth: rects.isEmpty ? 0 : rects.first.width,
      itemRects: rects,
      rowStarts: to.rowStarts,
      scrollExtent: to.scrollExtent,
    );
  }
}

AppResponsiveGridItemSizing _scaleSizing(
  AppResponsiveGridItemSizing sizing,
  double scale,
) => AppResponsiveGridItemSizing(
  minWidth: sizing.minWidth * scale,
  preferredWidth: sizing.preferredWidth * scale,
  maxWidth: sizing.maxWidth * scale,
  height: sizing.height == null ? null : sizing.height! * scale,
  aspectRatio: sizing.aspectRatio,
  flex: sizing.flex,
);

bool _sameInts(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _sameSizing(
  List<AppResponsiveGridItemSizing>? a,
  List<AppResponsiveGridItemSizing>? b,
) {
  if (a == null || b == null) return a == b;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].minWidth != b[i].minWidth ||
        a[i].preferredWidth != b[i].preferredWidth ||
        a[i].maxWidth != b[i].maxWidth ||
        a[i].height != b[i].height ||
        a[i].aspectRatio != b[i].aspectRatio ||
        a[i].flex != b[i].flex) {
      return false;
    }
  }
  return true;
}

/// Indexed geometry follows Flutter's SliverGridLayout contract, also used by
/// letsar/flutter_staggered_grid_view's MIT SliverPatternGridLayout.
class _SizedGridDelegate extends SliverGridDelegate {
  const _SizedGridDelegate(this.layout);
  final AppResponsiveGridLayout layout;
  @override
  SliverGridLayout getLayout(SliverConstraints constraints) =>
      _SizedGridLayout(layout);
  @override
  bool shouldRelayout(_SizedGridDelegate oldDelegate) {
    final a = layout.itemRects;
    final b = oldDelegate.layout.itemRects;
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return true;
    }
    return false;
  }
}

class _SizedGridLayout extends SliverGridLayout {
  const _SizedGridLayout(this.layout);
  final AppResponsiveGridLayout layout;
  @override
  double computeMaxScrollOffset(int childCount) {
    if (childCount == 0) return 0;
    if (childCount == layout.itemRects.length) return layout.scrollExtent;
    return layout.itemRects
        .take(childCount)
        .fold(0.0, (height, rect) => math.max(height, rect.bottom));
  }

  @override
  SliverGridGeometry getGeometryForChildIndex(int index) {
    final rect = layout.itemRects[index];
    return SliverGridGeometry(
      scrollOffset: rect.top,
      crossAxisOffset: rect.left,
      mainAxisExtent: rect.height,
      crossAxisExtent: rect.width,
    );
  }

  @override
  int getMinChildIndexForScrollOffset(double scrollOffset) {
    if (layout.rowStarts.isEmpty) return 0;
    var low = 0;
    var high = layout.rowStarts.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      final end = middle + 1 < layout.rowStarts.length
          ? layout.itemRects[layout.rowStarts[middle + 1]].top
          : layout.scrollExtent;
      if (end <= scrollOffset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return layout.rowStarts[math.min(low, layout.rowStarts.length - 1)];
  }

  @override
  int getMaxChildIndexForScrollOffset(double scrollOffset) {
    if (layout.rowStarts.isEmpty) return 0;
    var low = 0;
    var high = layout.rowStarts.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (layout.itemRects[layout.rowStarts[middle]].top <= scrollOffset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    final row = math.max(0, low - 1);
    return row + 1 < layout.rowStarts.length
        ? layout.rowStarts[row + 1] - 1
        : layout.itemRects.length - 1;
  }
}
