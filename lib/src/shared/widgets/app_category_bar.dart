import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart'
    show
        DragEndDetails,
        DragDownDetails,
        DragUpdateDetails,
        GestureDisposition,
        PanGestureRecognizer,
        PointerDeviceKind,
        PointerDownEvent,
        PointerHoverEvent,
        PointerScrollEvent,
        PointerSignalEvent;
import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';
import 'app_acrylic_material.dart';

/// A first-level category bar with a directly draggable underline.
///
/// Tapping and wheel changes use the Material [TabBar] controller and its
/// stock elastic indicator. Pressing the selected tab slot with a mouse, or
/// long-pressing it with touch, immediately enlarges a temporary underline and
/// gives it pointer ownership for live category switching. Releasing hands the
/// final geometry back to the same stock indicator.
class AppCategoryBar extends StatefulWidget {
  const AppCategoryBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.actions = const [],
  });

  /// Bar height. The underline drag gesture owns the whole selected slot.
  static const height = 52.0;

  /// Underline scale while the indicator is directly manipulated.
  static const indicatorDragScale = 1.14;

  /// Underline thickness at rest and while it is directly manipulated.
  static const indicatorThickness = 3.0;
  static const indicatorDragThickness = 6.0;

  /// Time used to reveal and release the direct-manipulation cue.
  static const indicatorScaleDuration = Duration(milliseconds: 60);

  /// Curve used to reveal and release the direct-manipulation cue.
  static const indicatorScaleCurve = Curves.easeOutCubic;

  /// Flutter's [TabController] defaults used by the PiliPlus reference.
  static const indicatorMoveDuration = Duration(milliseconds: 300);
  static const indicatorMoveCurve = Curves.ease;

  /// Wheel distance that advances one category.
  static const wheelStep = 24.0;

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<Widget> actions;

  @override
  State<AppCategoryBar> createState() => _AppCategoryBarState();
}

class _AppCategoryBarState extends State<AppCategoryBar>
    with TickerProviderStateMixin {
  final GlobalKey _surfaceKey = GlobalKey();
  late TabController _tabController;
  late final AnimationController _moveController;
  List<GlobalKey> _tabKeys = const [];
  List<double> _tabCenters = const [];
  List<double> _tabWidths = const [];
  double _indicatorLeft = 0;
  double _indicatorRight = 0;
  double _moveStartLeft = 0;
  double _moveStartRight = 0;
  double _moveEndLeft = 0;
  double _moveEndRight = 0;
  bool _moveForward = true;
  int _dragStartIndex = 0;
  double _viewportWidth = 0;
  double _dragStartCenter = 0;
  double _dragStartPointerX = 0;
  double _wheelAccumulator = 0;
  Duration? _lastWheelTimestamp;
  int _dragTargetIndex = 0;
  bool _dragMovingForward = true;
  bool _dragging = false;
  bool _dragEligible = false;
  bool _showCustomIndicator = false;
  bool _hoverSelectedSlot = false;
  int _indicatorVisibilityGeneration = 0;
  bool _metricsScheduled = false;
  double _dragPointerCenter = 0;

  @override
  void initState() {
    super.initState();
    _createTabController();
    _syncTabKeys();
    _moveController = AnimationController(
      vsync: this,
      duration: AppCategoryBar.indicatorMoveDuration,
    )..addListener(_handleMoveTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleMetricsCapture();
  }

  @override
  void didUpdateWidget(covariant AppCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final labelsChanged = !listEquals(oldWidget.labels, widget.labels);
    if (oldWidget.labels.length != widget.labels.length) {
      _tabController.dispose();
      _createTabController();
      _syncTabKeys();
      _tabCenters = const [];
      _tabWidths = const [];
      _indicatorLeft = 0;
      _indicatorRight = 0;
    }
    if (labelsChanged) {
      _scheduleMetricsCapture();
    }
    if (!_dragging &&
        widget.selectedIndex != oldWidget.selectedIndex &&
        widget.selectedIndex >= 0 &&
        widget.selectedIndex < widget.labels.length &&
        widget.selectedIndex != _tabController.index) {
      _animateTabTo(widget.selectedIndex);
    }
  }

  @override
  void dispose() {
    _moveController
      ..removeListener(_handleMoveTick)
      ..dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _createTabController() {
    _tabController = TabController(
      length: widget.labels.length,
      initialIndex: widget.selectedIndex.clamp(0, widget.labels.length - 1),
      animationDuration: AppCategoryBar.indicatorMoveDuration,
      vsync: this,
    );
  }

  void _syncTabKeys() {
    _tabKeys = [
      for (var index = 0; index < widget.labels.length; index++)
        GlobalKey(debugLabel: 'app-category-tab-$index'),
    ];
  }

  void _handleMoveTick() {
    if (!mounted) return;
    final geometry = _geometryAtMoveProgress(_moveController.value);
    setState(() {
      _indicatorLeft = geometry.left;
      _indicatorRight = geometry.right;
    });
  }

  void _scheduleMetricsCapture() {
    if (_metricsScheduled || !mounted) return;
    _metricsScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _metricsScheduled = false;
      _captureTabMetrics();
    });
  }

  void _captureTabMetrics() {
    if (!mounted) return;
    final surfaceBox =
        _surfaceKey.currentContext?.findRenderObject() as RenderBox?;
    if (surfaceBox == null || !surfaceBox.hasSize) return;

    final centers = <double>[];
    final widths = <double>[];
    for (final key in _tabKeys) {
      final tabBox = key.currentContext?.findRenderObject() as RenderBox?;
      if (tabBox == null || !tabBox.hasSize) return;
      final topLeft = tabBox.localToGlobal(Offset.zero, ancestor: surfaceBox);
      centers.add(topLeft.dx + tabBox.size.width / 2);
      widths.add(tabBox.size.width);
    }
    if (centers.length != widget.labels.length) return;

    final metricsChanged =
        !listEquals(centers, _tabCenters) ||
        !listEquals(widths, _tabWidths) ||
        surfaceBox.size.width != _viewportWidth;
    if (!metricsChanged) return;

    final selectedIndex = widget.selectedIndex.clamp(
      0,
      widget.labels.length - 1,
    );
    final targetWidth = _indicatorWidthForIndex(selectedIndex, widths);
    setState(() {
      _tabCenters = centers;
      _tabWidths = widths;
      _viewportWidth = surfaceBox.size.width;
      if (!_dragging && !_moveController.isAnimating) {
        _indicatorLeft = centers[selectedIndex] - targetWidth / 2;
        _indicatorRight = centers[selectedIndex] + targetWidth / 2;
      }
    });
    if (_dragging || _moveController.isAnimating) return;

    if (_tabController.index != selectedIndex) {
      _animateTabTo(selectedIndex);
    }
  }

  double _indicatorWidthForIndex(int index, [List<double>? widths]) {
    final source = widths ?? _tabWidths;
    return source[index];
  }

  ({double left, double right})? _geometryForIndex(int index) {
    if (_tabCenters.isEmpty || _tabWidths.length != _tabCenters.length) {
      return null;
    }
    final boundedIndex = index.clamp(0, _tabCenters.length - 1);
    final half = _indicatorWidthForIndex(boundedIndex) / 2;
    return (
      left: _tabCenters[boundedIndex] - half,
      right: _tabCenters[boundedIndex] + half,
    );
  }

  int _indexForCenter(double center) {
    if (_tabCenters.length <= 1) return 0;
    var nearest = 0;
    var nearestDistance = double.infinity;
    for (var index = 0; index < _tabCenters.length; index++) {
      final distance = (center - _tabCenters[index]).abs();
      if (distance >= nearestDistance) continue;
      nearest = index;
      nearestDistance = distance;
    }
    return nearest;
  }

  double _boundedCenter(double center, double width) {
    if (_viewportWidth <= 0) return center;
    if (_viewportWidth <= width) return _viewportWidth / 2;
    return center.clamp(width / 2, _viewportWidth - width / 2).toDouble();
  }

  ({double left, double right}) _boundedGeometry(double left, double right) {
    final width = math.min(right - left, _viewportWidth);
    final boundedCenter = _boundedCenter((left + right) / 2, width);
    return (left: boundedCenter - width / 2, right: boundedCenter + width / 2);
  }

  double _accelerateInterpolation(double fraction) {
    return 1 - math.cos(fraction.clamp(0.0, 1.0) * math.pi / 2);
  }

  double _decelerateInterpolation(double fraction) {
    return math.sin(fraction.clamp(0.0, 1.0) * math.pi / 2);
  }

  /// Mirrors Flutter's `_IndicatorPainter._applyElasticEffect`.
  ///
  /// During a forward move the leading edge decelerates while the trailing
  /// edge accelerates. Reverse drags swap the two fractions.
  ({double left, double right}) _elasticEdges({
    required double startLeft,
    required double startRight,
    required double endLeft,
    required double endRight,
    required double progress,
    required bool movingForward,
    bool applyMoveCurve = true,
  }) {
    final clampedProgress = progress.clamp(0.0, 1.0);
    final t = applyMoveCurve
        ? AppCategoryBar.indicatorMoveCurve
              .transform(clampedProgress)
              .toDouble()
        : clampedProgress;
    final accelerate = _accelerateInterpolation(t);
    final decelerate = _decelerateInterpolation(t);
    final leftFraction = movingForward ? accelerate : decelerate;
    final rightFraction = movingForward ? decelerate : accelerate;
    return (
      left: startLeft + (endLeft - startLeft) * leftFraction,
      right: startRight + (endRight - startRight) * rightFraction,
    );
  }

  ({double left, double right})? _dragGeometryForCenter(
    double center, {
    required bool movingForward,
  }) {
    if (_tabCenters.isEmpty || _tabWidths.length != _tabCenters.length) {
      return null;
    }
    if (_tabCenters.length == 1) {
      final only = _geometryForIndex(0)!;
      return _boundedGeometry(only.left, only.right);
    }

    final clampedCenter = center
        .clamp(_tabCenters.first, _tabCenters.last)
        .toDouble();
    if (clampedCenter <= _tabCenters.first) {
      final first = _geometryForIndex(0)!;
      return _boundedGeometry(first.left, first.right);
    }
    if (clampedCenter >= _tabCenters.last) {
      final lastIndex = _tabCenters.length - 1;
      final last = _geometryForIndex(lastIndex)!;
      return _boundedGeometry(last.left, last.right);
    }

    for (var index = 0; index < _tabCenters.length - 1; index++) {
      final start = _tabCenters[index];
      final end = _tabCenters[index + 1];
      if (clampedCenter > end) continue;
      final span = end - start;
      final progress = span == 0
          ? 0.0
          : ((clampedCenter - start) / span).clamp(0.0, 1.0);
      final from = _geometryForIndex(index)!;
      final to = _geometryForIndex(index + 1)!;
      final source = movingForward ? from : to;
      final target = movingForward ? to : from;
      final edgeProgress = movingForward ? progress : 1 - progress;
      final geometry = _elasticEdges(
        startLeft: source.left,
        startRight: source.right,
        endLeft: target.left,
        endRight: target.right,
        progress: edgeProgress,
        movingForward: movingForward,
        applyMoveCurve: false,
      );
      return _boundedGeometry(geometry.left, geometry.right);
    }

    final lastIndex = _tabCenters.length - 1;
    final last = _geometryForIndex(lastIndex)!;
    return _boundedGeometry(last.left, last.right);
  }

  void _applyIndicatorGeometry(double left, double right) {
    if (!mounted) return;
    setState(() {
      _indicatorLeft = left;
      _indicatorRight = right;
    });
  }

  /// Mirrors Flutter's _IndicatorPainter._applyElasticEffect used by the
  /// PiliPlus tab bar. The controller animates with [Curves.ease] before the
  /// left and right edges converge with opposing sine interpolation.
  ({double left, double right}) _geometryAtMoveProgress(double progress) {
    return _elasticEdges(
      startLeft: _moveStartLeft,
      startRight: _moveStartRight,
      endLeft: _moveEndLeft,
      endRight: _moveEndRight,
      progress: progress,
      movingForward: _moveForward,
    );
  }

  void _animateTabTo(int index) {
    if (index < 0 || index >= widget.labels.length) return;
    _tabController.animateTo(
      index,
      duration: AppCategoryBar.indicatorMoveDuration,
      curve: AppCategoryBar.indicatorMoveCurve,
    );
  }

  void _handleTabTap(int index) {
    if (index == widget.selectedIndex) return;
    widget.onSelected(index);
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (_dragging || event is! PointerScrollEvent) return;
    final delta = event.scrollDelta.dy;
    if (delta == 0) return;

    final timestamp = event.timeStamp;
    if (_lastWheelTimestamp == null ||
        timestamp - _lastWheelTimestamp! > const Duration(milliseconds: 220)) {
      _wheelAccumulator = 0;
    }
    _lastWheelTimestamp = timestamp;
    _wheelAccumulator += delta;
    if (_wheelAccumulator.abs() < AppCategoryBar.wheelStep) return;

    final direction = _wheelAccumulator.isNegative ? -1 : 1;
    _wheelAccumulator = 0;
    final next = (widget.selectedIndex + direction)
        .clamp(0, widget.labels.length - 1)
        .toInt();
    if (next == widget.selectedIndex) return;
    widget.onSelected(next);
    _animateTabTo(next);
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    _beginDrag(details.globalPosition);
  }

  void _beginDrag(Offset globalPosition) {
    if (_dragEligible) return;
    final surfaceBox =
        _surfaceKey.currentContext?.findRenderObject() as RenderBox?;
    if (surfaceBox == null) return;
    final localPointer = surfaceBox.globalToLocal(globalPosition);
    _moveController.stop();
    _dragStartCenter = (_indicatorLeft + _indicatorRight) / 2;
    _dragStartPointerX = localPointer.dx;
    _dragPointerCenter = _dragStartCenter;
    _dragStartIndex = _tabController.index;
    _dragTargetIndex = widget.selectedIndex.clamp(0, widget.labels.length - 1);
    _dragEligible = true;
    _dragging = true;
    _showCustomIndicator = true;
    setState(() {});
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    _updateDrag(details.globalPosition);
  }

  void _updateDrag(Offset globalPosition) {
    if (!_dragEligible) return;
    final surfaceBox =
        _surfaceKey.currentContext?.findRenderObject() as RenderBox?;
    if (surfaceBox == null) return;
    final localPointer = surfaceBox.globalToLocal(globalPosition);
    final proposedCenter =
        _dragStartCenter + localPointer.dx - _dragStartPointerX;
    if (proposedCenter != _dragPointerCenter) {
      _dragMovingForward = proposedCenter > _dragPointerCenter;
    }
    final geometry = _dragGeometryForCenter(
      proposedCenter,
      movingForward: _dragMovingForward,
    );
    if (geometry == null) return;
    _dragPointerCenter = proposedCenter
        .clamp(_tabCenters.first, _tabCenters.last)
        .toDouble();
    _applyIndicatorGeometry(geometry.left, geometry.right);

    final nextIndex = _indexForCenter(_dragPointerCenter);
    if (nextIndex == _dragTargetIndex) return;
    _dragTargetIndex = nextIndex;
    _tabController.index = nextIndex;
    if (nextIndex != widget.selectedIndex) {
      widget.onSelected(nextIndex);
    }
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    _finishDrag();
  }

  void _handleLongPressCancel() {
    _finishDrag();
  }

  void _handleMousePanDown(DragDownDetails details) {
    _beginDrag(details.globalPosition);
  }

  void _handleMousePanUpdate(DragUpdateDetails details) {
    _updateDrag(details.globalPosition);
  }

  void _handleMousePanEnd(DragEndDetails details) {
    _finishDrag();
  }

  void _handleMousePanCancel() {
    _finishDrag();
  }

  void _finishDrag() {
    if (!_dragEligible) return;
    final index = _indexForCenter(_dragPointerCenter);
    final target = _geometryForIndex(index);
    final generation = ++_indicatorVisibilityGeneration;
    var releaseDuration = AppCategoryBar.indicatorScaleDuration;
    if (target != null &&
        !MediaQuery.disableAnimationsOf(context) &&
        (_indicatorLeft != target.left || _indicatorRight != target.right)) {
      _moveStartLeft = _indicatorLeft;
      _moveStartRight = _indicatorRight;
      _moveEndLeft = target.left;
      _moveEndRight = target.right;
      final currentCenter = (_indicatorLeft + _indicatorRight) / 2;
      final targetCenter = (target.left + target.right) / 2;
      _moveForward = index == _dragStartIndex
          ? targetCenter >= currentCenter
          : index > _dragStartIndex;
      _moveController.forward(from: 0);
      releaseDuration = AppCategoryBar.indicatorMoveDuration;
    } else if (target != null) {
      _indicatorLeft = target.left;
      _indicatorRight = target.right;
    }
    _dragging = false;
    _dragEligible = false;
    setState(() {});
    if (index != widget.selectedIndex) {
      _tabController.index = index;
      widget.onSelected(index);
    }
    Future<void>.delayed(releaseDuration, () {
      if (!mounted || generation != _indicatorVisibilityGeneration) return;
      setState(() => _showCustomIndicator = false);
    });
  }

  bool _mouseDragContains(Offset localPosition) {
    if (_tabCenters.isEmpty || _tabWidths.length != _tabCenters.length) {
      return false;
    }
    final index = widget.selectedIndex.clamp(0, widget.labels.length - 1);
    final center = _tabCenters[index];
    final halfWidth = _tabWidths[index] / 2 + 12;
    return localPosition.dx >= center - halfWidth &&
        localPosition.dx <= center + halfWidth;
  }

  /// Signals that the selected label can be grabbed with the mouse.
  void _handleSurfaceHover(PointerHoverEvent event) {
    final inside = _mouseDragContains(event.localPosition);
    if (inside == _hoverSelectedSlot) return;
    setState(() => _hoverSelectedSlot = inside);
  }

  Widget _draggableIndicator(Color color) {
    final width = math.min(_indicatorRight - _indicatorLeft, _viewportWidth);
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      child: Transform.translate(
        key: const ValueKey('app-category-indicator-transform'),
        offset: Offset(_indicatorLeft, 0),
        child: SizedBox(
          width: width,
          child: MouseRegion(
            cursor: _dragging
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            child: Align(
              key: const ValueKey('app-category-indicator-drag-region'),
              alignment: Alignment.bottomCenter,
              child: _AppCategoryIndicatorUnderline(
                active: _dragging,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = theme.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w500,
    );
    final desktop = AppUiTokens.usesDesktopLayout(context);
    final textScaler = MediaQuery.textScalerOf(context);
    var labelHeight = 0.0;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: textScaler,
      maxLines: 1,
    );
    for (final label in widget.labels) {
      painter.text = TextSpan(text: label, style: style);
      painter.layout();
      labelHeight = math.max(labelHeight, painter.height);
    }
    painter.dispose();
    final barHeight = math.max(
      desktop ? AppUiTokens.desktopCategoryBarHeight : AppCategoryBar.height,
      labelHeight + (desktop ? 16 : 24),
    );
    _scheduleMetricsCapture();
    return Material(
      color: AppAcrylicMaterial.windowFill(context, colors.surface),
      child: SizedBox(
        height: barHeight,
        child: Row(
          children: [
            Expanded(
              child: Listener(
                key: const ValueKey('app-category-wheel-listener'),
                behavior: HitTestBehavior.opaque,
                onPointerSignal: _handlePointerSignal,
                child: RawGestureDetector(
                  key: const ValueKey('app-category-mouse-drag-region'),
                  behavior: HitTestBehavior.translucent,
                  gestures: {
                    _ImmediateMousePanGestureRecognizer:
                        GestureRecognizerFactoryWithHandlers<
                          _ImmediateMousePanGestureRecognizer
                        >(
                          () => _ImmediateMousePanGestureRecognizer(
                            isPointerEligible: _mouseDragContains,
                          ),
                          (recognizer) {
                            recognizer
                              ..onDown = _handleMousePanDown
                              ..onUpdate = _handleMousePanUpdate
                              ..onEnd = _handleMousePanEnd
                              ..onCancel = _handleMousePanCancel;
                          },
                        ),
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    supportedDevices: const {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.stylus,
                      PointerDeviceKind.invertedStylus,
                    },
                    onLongPressStart: _handleLongPressStart,
                    onLongPressMoveUpdate: _handleLongPressMoveUpdate,
                    onLongPressEnd: _handleLongPressEnd,
                    onLongPressCancel: _handleLongPressCancel,
                    child: Stack(
                      key: _surfaceKey,
                      fit: StackFit.expand,
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned.fill(
                          child: MouseRegion(
                            cursor: _dragging
                                ? SystemMouseCursors.grabbing
                                : _hoverSelectedSlot
                                ? SystemMouseCursors.grab
                                : MouseCursor.defer,
                            onHover: _handleSurfaceHover,
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (_) {
                                _scheduleMetricsCapture();
                                return false;
                              },
                              child: TabBar(
                                key: const ValueKey('app-category-tab-bar'),
                                controller: _tabController,
                                // Matches the video-detail TabBar in PiliPlus:
                                // primary M3, label-sized elastic indicator,
                                // 3dp underline, 300ms Curves.ease controller.
                                isScrollable: true,
                                tabAlignment: TabAlignment.start,
                                padding: EdgeInsets.symmetric(
                                  horizontal: desktop ? 12 : 20,
                                ),
                                labelPadding: EdgeInsets.symmetric(
                                  horizontal: desktop ? 10 : 12,
                                ),
                                textScaler: textScaler,
                                indicatorSize: TabBarIndicatorSize.label,
                                indicatorAnimation:
                                    TabIndicatorAnimation.elastic,
                                indicatorPadding: EdgeInsets.zero,
                                indicatorWeight:
                                    AppCategoryBar.indicatorThickness,
                                indicatorColor: colors.primary,
                                indicator: _showCustomIndicator
                                    ? const BoxDecoration(
                                        color: Colors.transparent,
                                      )
                                    : null,
                                dividerColor: Colors.transparent,
                                dividerHeight: 0,
                                labelColor: colors.primary,
                                unselectedLabelColor: colors.onSurfaceVariant,
                                labelStyle: style,
                                unselectedLabelStyle: style,
                                tabs: [
                                  for (
                                    var index = 0;
                                    index < widget.labels.length;
                                    index++
                                  )
                                    Tab(
                                      key: _tabKeys[index],
                                      height:
                                          barHeight -
                                          AppCategoryBar.indicatorThickness,
                                      text: widget.labels[index],
                                    ),
                                ],
                                onTap: _handleTabTap,
                              ),
                            ),
                          ),
                        ),
                        if (_showCustomIndicator &&
                            _viewportWidth > 0 &&
                            _indicatorRight > _indicatorLeft)
                          _draggableIndicator(colors.primary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: widget.actions,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AppCategoryIndicatorUnderline extends StatelessWidget {
  const _AppCategoryIndicatorUnderline({
    required this.active,
    required this.color,
  });

  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const dragScale = AppCategoryBar.indicatorDragScale;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('app-category-indicator-scale'),
      tween: Tween<double>(end: active ? dragScale : 1),
      duration: reduceMotion
          ? Duration.zero
          : AppCategoryBar.indicatorScaleDuration,
      curve: AppCategoryBar.indicatorScaleCurve,
      builder: (context, scale, _) {
        final progress = dragScale == 1
            ? 0.0
            : ((scale - 1) / (dragScale - 1)).clamp(0.0, 1.0);
        final thickness =
            AppCategoryBar.indicatorThickness +
            (AppCategoryBar.indicatorDragThickness -
                    AppCategoryBar.indicatorThickness) *
                progress;
        return Transform.scale(
          key: const ValueKey('app-category-indicator-scale-transform'),
          scale: scale,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            key: const ValueKey('app-category-indicator-surface'),
            width: double.infinity,
            height: thickness,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(3),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ImmediateMousePanGestureRecognizer extends PanGestureRecognizer {
  _ImmediateMousePanGestureRecognizer({required this.isPointerEligible})
    : super(supportedDevices: const {PointerDeviceKind.mouse});

  final bool Function(Offset localPosition) isPointerEligible;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (!isPointerEligible(event.localPosition)) return;
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
