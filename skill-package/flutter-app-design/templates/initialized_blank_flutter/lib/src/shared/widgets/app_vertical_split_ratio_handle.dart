import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

const appVerticalSplitRatioHandleHitWidth = 24.0;
const appVerticalSplitRatioHandleIdleWidth = 4.0;
const appVerticalSplitRatioHandleHoverWidth = 8.0;
const appVerticalSplitRatioHandleActiveWidth = 12.0;
const appVerticalSplitRatioHandleIdleHeight = 60.0;
const appVerticalSplitRatioHandleHoverHeight = 62.0;
const appVerticalSplitRatioHandleActiveHeight = 64.0;
const appVerticalSplitRatioHandleStateDuration = Duration(milliseconds: 120);
const appNavigationRatioHandleHitWidth = 32.0;

enum AppSplitRatioHandleStyle { standard, navigation }

/// Reusable vertical handle for changing the horizontal ratio of two panes.
///
/// The ratio callback is always clamped to [minRatio]..[maxRatio]. Direct drag
/// updates remain 1:1 with the pointer. Overscroll is visual only: excess drag
/// moves the bar by 20% up to 24dp, then springs back with mass 1,
/// stiffness 420 and damping 30.
///
/// Keyboard: Left/Right = 8dp, Shift+Left/Right = 32dp, Home/End = bounds.
/// Double click resets to [resetRatio].
class AppVerticalSplitRatioHandle extends StatefulWidget {
  const AppVerticalSplitRatioHandle({
    super.key,
    required this.ratio,
    required this.availableExtent,
    required this.onRatioChanged,
    this.onChangeEnd,
    this.minRatio = 1 / 7,
    this.maxRatio = 6 / 7,
    this.resetRatio = 0.3,
    this.semanticsLabel = '调整左右比例',
    this.style = AppSplitRatioHandleStyle.standard,
  }) : assert(minRatio >= 0 && minRatio < maxRatio && maxRatio <= 1);

  final double ratio;
  final double availableExtent;
  final ValueChanged<double> onRatioChanged;
  final VoidCallback? onChangeEnd;
  final double minRatio;
  final double maxRatio;
  final double resetRatio;
  final String semanticsLabel;
  final AppSplitRatioHandleStyle style;

  @override
  State<AppVerticalSplitRatioHandle> createState() =>
      _AppVerticalSplitRatioHandleState();
}

class _AppVerticalSplitRatioHandleState
    extends State<AppVerticalSplitRatioHandle>
    with SingleTickerProviderStateMixin {
  late final FocusNode _focusNode;
  late final AnimationController _overscrollController;
  bool _hovered = false;
  bool _focused = false;
  bool _focusHighlighted = false;
  bool _pointerFocused = false;
  bool _hoverSuppressed = false;
  bool _dragging = false;
  bool _routeCurrent = true;
  bool _routeHoverSuppressed = false;
  double _dragStartRatio = 0;
  double _dragDelta = 0;

  double get _extent => math.max(widget.availableExtent, 1);
  double get _ratio =>
      widget.ratio.clamp(widget.minRatio, widget.maxRatio).toDouble();

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(debugLabel: 'AppVerticalSplitRatioHandle');
    FocusManager.instance.addHighlightModeListener(
      _handleFocusHighlightModeChange,
    );
    _overscrollController = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current == _routeCurrent) return;
    _routeCurrent = current;
    _hovered = false;
    _dragging = false;
    _pointerFocused = true;
    _focusHighlighted = false;
    _hoverSuppressed = true;
    _routeHoverSuppressed = true;
    _overscrollController.stop();
    _overscrollController.value = 0;
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(
      _handleFocusHighlightModeChange,
    );
    _focusNode.dispose();
    _overscrollController.dispose();
    super.dispose();
  }

  /// Only keyboard-driven focus keeps the bar in its active shape. A pointer
  /// drag also requests focus so the bar stays keyboard reachable afterwards,
  /// but that focus must not pin the bar wide once the drag ends.
  void _handleFocusHighlightModeChange(FocusHighlightMode mode) {
    final highlighted =
        _focused && !_pointerFocused && mode == FocusHighlightMode.traditional;
    if (!mounted || highlighted == _focusHighlighted) return;
    setState(() => _focusHighlighted = highlighted);
  }

  bool _shouldHighlightFocus() =>
      _focused &&
      !_pointerFocused &&
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  void _onPointerDown() {
    setState(() {
      _pointerFocused = true;
      _focusHighlighted = false;
    });
  }

  void _commit(double value, {bool end = false}) {
    widget.onRatioChanged(
      value.clamp(widget.minRatio, widget.maxRatio).toDouble(),
    );
    if (end) widget.onChangeEnd?.call();
  }

  void _commitPixelDelta(double logicalPixels) {
    _commit(_ratio + logicalPixels / _extent, end: true);
  }

  void _reset() {
    _focusNode.requestFocus();
    _commit(widget.resetRatio, end: true);
  }

  void _onDragStart(DragStartDetails details) {
    _focusNode.requestFocus();
    _overscrollController.stop();
    _overscrollController.value = 0;
    setState(() {
      _dragging = true;
      _pointerFocused = true;
      _focusHighlighted = false;
      _hoverSuppressed = false;
      _dragStartRatio = _ratio;
      _dragDelta = 0;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDelta += details.delta.dx;
    final rawRatio = _dragStartRatio + _dragDelta / _extent;
    final clamped = rawRatio.clamp(widget.minRatio, widget.maxRatio).toDouble();
    widget.onRatioChanged(clamped);

    final overflowPixels = (rawRatio - clamped) * _extent;
    _overscrollController.value = (overflowPixels * 0.20).clamp(-24.0, 24.0);
  }

  void _onDragEnd() {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _pointerFocused = true;
      _focusHighlighted = false;
      _hoverSuppressed = true;
    });
    widget.onChangeEnd?.call();
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      _overscrollController.value = 0;
      return;
    }
    _overscrollController.animateWith(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 420, damping: 30),
        _overscrollController.value,
        0,
        0,
      ),
    );
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.arrowLeft &&
        event.logicalKey != LogicalKeyboardKey.arrowRight &&
        event.logicalKey != LogicalKeyboardKey.home &&
        event.logicalKey != LogicalKeyboardKey.end) {
      return KeyEventResult.ignored;
    }
    setState(() {
      _pointerFocused = false;
      _hoverSuppressed = false;
      _focusHighlighted = _focused;
    });
    final large = HardwareKeyboard.instance.isShiftPressed;
    final step = large ? 32.0 : 8.0;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _commitPixelDelta(-step);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowRight:
        _commitPixelDelta(step);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.home:
        _commit(widget.minRatio, end: true);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.end:
        _commit(widget.maxRatio, end: true);
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    // Dragging or a keyboard highlight is the only "grabbed" state. Hovering
    // stays a lighter invitation, so letting go of the pointer visibly shrinks
    // the bar even while the cursor is still on it.
    final grabbed = _dragging || _focusHighlighted;
    final hovering = _hovered && !_hoverSuppressed && !grabbed;
    final percent = (_ratio * 100).round();
    final navigation = widget.style == AppSplitRatioHandleStyle.navigation;
    final width = navigation
        ? grabbed
              ? 14.0
              : hovering
              ? 10.0
              : 4.0
        : grabbed
        ? appVerticalSplitRatioHandleActiveWidth
        : hovering
        ? appVerticalSplitRatioHandleHoverWidth
        : appVerticalSplitRatioHandleIdleWidth;
    final height = navigation
        ? grabbed
              ? 72.0
              : hovering
              ? 64.0
              : 56.0
        : grabbed
        ? appVerticalSplitRatioHandleActiveHeight
        : hovering
        ? appVerticalSplitRatioHandleHoverHeight
        : appVerticalSplitRatioHandleIdleHeight;

    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() {
        _hovered = true;
        if (!_routeHoverSuppressed) _hoverSuppressed = false;
      }),
      onHover: (event) {
        if (!_routeCurrent ||
            event.delta == Offset.zero ||
            !_routeHoverSuppressed) {
          return;
        }
        setState(() {
          _routeHoverSuppressed = false;
          _hoverSuppressed = false;
          _hovered = true;
        });
      },
      onExit: (_) => setState(() {
        _hovered = false;
        if (!_routeHoverSuppressed) _hoverSuppressed = false;
      }),
      child: Listener(
        onPointerDown: (_) => _onPointerDown(),
        child: Focus(
          focusNode: _focusNode,
          onFocusChange: (value) => setState(() {
            _focused = value;
            // Route restoration preserves pointer focus; only a handled key
            // explicitly changes it to keyboard activation.
            _focusHighlighted = value && _shouldHighlightFocus();
          }),
          onKeyEvent: _onKeyEvent,
          child: Semantics(
            label: widget.semanticsLabel,
            value: '$percent%',
            increasedValue:
                '${((_ratio + 8 / _extent).clamp(widget.minRatio, widget.maxRatio) * 100).round()}%',
            decreasedValue:
                '${((_ratio - 8 / _extent).clamp(widget.minRatio, widget.maxRatio) * 100).round()}%',
            onIncrease: () => _commitPixelDelta(8),
            onDecrease: () => _commitPixelDelta(-8),
            child: GestureDetector(
              key: const ValueKey('app-vertical-split-ratio-handle'),
              behavior: HitTestBehavior.translucent,
              onDoubleTap: _reset,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: _onDragUpdate,
              onHorizontalDragEnd: (_) => _onDragEnd(),
              onHorizontalDragCancel: _onDragEnd,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 96),
                child: SizedBox(
                  width: navigation
                      ? appNavigationRatioHandleHitWidth
                      : appVerticalSplitRatioHandleHitWidth,
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(_overscrollController.value, 0),
                      child: AnimatedContainer(
                        key: const ValueKey('app-vertical-split-ratio-bar'),
                        duration: reduceMotion
                            ? Duration.zero
                            : appVerticalSplitRatioHandleStateDuration,
                        curve: Curves.easeOutCubic,
                        width: width,
                        height: height,
                        decoration: BoxDecoration(
                          color: grabbed || hovering
                              ? scheme.primary
                              : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(width / 2),
                        ),
                        child: navigation
                            ? Column(
                                key: const ValueKey(
                                  'app-navigation-resize-grip',
                                ),
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (var dot = 0; dot < 3; dot++)
                                    Container(
                                      width: 2,
                                      height: 2,
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: grabbed || hovering
                                            ? scheme.onPrimary
                                            : scheme.onSurfaceVariant,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
