import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../motion/app_motion.dart';
import 'adaptive_navigation_bar.dart';
import 'liquid_glass/liquid_glass_background.dart';
import 'liquid_glass/liquid_glass_surface.dart';

/// One live page below a floating navigation bar. The page body is mounted
/// exactly once, so scrolling, forms and selection keep their state while the
/// bar samples the content underneath it.
class AppLiquidGlassPage extends StatefulWidget {
  const AppLiquidGlassPage({
    super.key,
    required this.body,
    required this.bottomNavigationBar,
  });

  final Widget body;
  final AppLiquidGlassBottomBar bottomNavigationBar;

  static Future<void>? _prewarmFuture;

  /// Compiles the glass shader once. Repeated callers share the same future.
  /// Call after the app's first frame to keep startup rendering responsive.
  static Future<void> prewarm() =>
      _prewarmFuture ??= LiquidGlassShader.prewarm();

  @override
  State<AppLiquidGlassPage> createState() => _AppLiquidGlassPageState();
}

class _AppLiquidGlassPageState extends State<AppLiquidGlassPage> {
  late final LiquidGlassBackgroundController _background =
      LiquidGlassBackgroundController();

  @override
  void dispose() {
    _background.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LiquidGlassScope(
      controller: _background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // The body keeps one retained layer that the bar samples from.
          LiquidGlassBackgroundBoundary(
            key: _background.boundaryKey,
            onChanged: _background.handleBackgroundChanged,
            child: Material(
              type: MaterialType.transparency,
              child: widget.body,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: widget.bottomNavigationBar,
          ),
        ],
      ),
    );
  }
}

/// Floating capsule navigation with a real-time refracting glass surface.
///
/// The selected destination carries a lens that magnifies the page beneath it.
/// Dragging anywhere on the bar moves that lens with the pointer; the selection
/// is committed once on release and springs back into its slot.
class AppLiquidGlassBottomBar extends StatefulWidget {
  const AppLiquidGlassBottomBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  State<AppLiquidGlassBottomBar> createState() =>
      _AppLiquidGlassBottomBarState();
}

class _AppLiquidGlassBottomBarState extends State<AppLiquidGlassBottomBar>
    with TickerProviderStateMixin {
  static const double _maxWidth = 520;
  static const EdgeInsets _safeArea = EdgeInsets.fromLTRB(12, 0, 12, 12);

  final GlobalKey _barKey = GlobalKey(debugLabel: 'liquid-glass-bar');

  late final AnimationController _lensMotion;
  late final AnimationController _lift;

  double _lensSlot = 0.5;
  double _lensTarget = 0.5;

  bool _reduceMotion = false;
  LiquidGlassBackgroundController? _background;
  ui.FragmentShader? _shader;
  bool _shaderRequested = false;

  @override
  void initState() {
    super.initState();
    _lensSlot = _clampedSlot(widget.selectedIndex + 0.5);
    _lensTarget = _lensSlot;
    _lensMotion = AnimationController.unbounded(vsync: this, value: _lensSlot)
      ..addListener(_tickLens);
    _lensMotion.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _lensMotion.value = _lensTarget;
      }
    });
    _lift = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
    )..addListener(() => setState(() {}));
    _ensureShader();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = LiquidGlassScope.maybeOf(context);
    if (controller != _background) {
      _background?.removeListener(_handleTextureChanged);
      _background = controller;
      _background?.addListener(_handleTextureChanged);
    }
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion && !_reduceMotion && _lensMotion.isAnimating) {
      _lensMotion.stop();
      _lensSlot = _clampedSlot(widget.selectedIndex + 0.5);
      _lensTarget = _lensSlot;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _lensMotion.value = _lensTarget;
      });
    }
    _reduceMotion = reduceMotion;
    _scheduleGeometrySync();
  }

  @override
  void didUpdateWidget(AppLiquidGlassBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.destinations.length != oldWidget.destinations.length) {
      final velocity = _lensMotion.isAnimating ? _lensMotion.velocity : 0.0;
      _animateLensTo(
        _clampedSlot(widget.selectedIndex + 0.5),
        velocity: velocity,
      );
    }
  }

  @override
  void dispose() {
    _background?.removeListener(_handleTextureChanged);
    _lensMotion.dispose();
    _lift.dispose();
    _shader?.dispose();
    super.dispose();
  }

  void _ensureShader() {
    if (_shaderRequested) return;
    _shaderRequested = true;
    final program = LiquidGlassShader.program;
    if (program != null) {
      _shader = program.fragmentShader();
      return;
    }
    LiquidGlassShader.prewarm().then((_) {
      if (!mounted) return;
      final loaded = LiquidGlassShader.program;
      if (loaded != null) {
        setState(() => _shader = loaded.fragmentShader());
      }
    });
  }

  void _handleTextureChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleGeometrySync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = _background;
      final barBox = _barKey.currentContext?.findRenderObject();
      if (controller == null || barBox is! RenderBox || !barBox.hasSize) {
        return;
      }
      final ratio = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1;
      controller.updateGeometry(barBox, pixelRatio: ratio.clamp(1.0, 2.0));
    });
  }

  void _tickLens() {
    if (!mounted) return;
    setState(() => _lensSlot = _lensMotion.value);
  }

  double _clampedSlot(double value) {
    final count = widget.destinations.length;
    if (count == 0) return 0.5;
    return value.clamp(0.5, count - 0.5);
  }

  void _animateLensTo(double target, {double velocity = 0}) {
    final count = widget.destinations.length;
    if (count == 0) {
      _lensMotion.stop();
      _lensMotion.value = 0.5;
      return;
    }
    target = _clampedSlot(target);
    _lensTarget = target;
    _lensMotion.stop();
    if (_reduceMotion ||
        ((target - _lensMotion.value).abs() < 0.0001 && velocity.abs() < 1)) {
      _lensMotion.value = target;
      return;
    }
    _lensMotion.animateWith(
      SpringSimulation(
        AppMotionTokens.criticalSpring,
        _lensMotion.value,
        target,
        velocity,
      ),
    );
  }

  void _setPressed(bool pressed) {
    if (_reduceMotion) {
      if (_lift.isAnimating) _lift.stop();
      if (_lift.value != 0) _lift.value = 0;
      return;
    }
    if (pressed) {
      _lift.forward();
    } else {
      _lift.reverse();
    }
  }

  int _indexAt(double slot) {
    final count = widget.destinations.length;
    if (count == 0) return -1;
    return (slot - 0.5).round().clamp(0, count - 1);
  }

  void _commit(int index) {
    if (index < 0 || index >= widget.destinations.length) return;
    if (index == widget.selectedIndex) return;
    widget.onDestinationSelected(index);
  }

  void _activate(int index) {
    _setPressed(false);
    _commit(index);
    _animateLensTo(widget.selectedIndex + 0.5);
  }

  void _onDragStart(DragStartDetails details) {
    _lensMotion.stop();
    _setPressed(true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final count = widget.destinations.length;
    final barBox = _barKey.currentContext?.findRenderObject();
    if (count == 0 || barBox is! RenderBox || !barBox.hasSize) return;
    final width = barBox.size.width;
    if (width <= 0) return;
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final inset = _contentInset(_isCompact(width, count));
    final itemWidth = (width - inset * 2) / count;
    if (itemWidth <= 0) return;
    // Move relative to the current lens position so grabbing its edge does not
    // snap the highlight under the pointer. DragStartBehavior.down keeps the
    // movement before direction lock as part of the first delta.
    final delta = direction == TextDirection.rtl
        ? -details.delta.dx
        : details.delta.dx;
    _lensMotion.stop();
    _lensMotion.value = (_lensMotion.value + delta / itemWidth).clamp(
      0.5,
      count - 0.5,
    );
  }

  void _onDragEnd(DragEndDetails details) {
    _setPressed(false);
    final index = _indexAt(_lensSlot);
    if (index < 0) return;
    final velocity = _slotVelocity(details.velocity.pixelsPerSecond.dx);
    _commit(index);
    _animateLensTo(widget.selectedIndex + 0.5, velocity: velocity);
  }

  void _onDragCancel() {
    _setPressed(false);
    _animateLensTo(widget.selectedIndex + 0.5);
  }

  double _slotToX(
    double slot,
    double width,
    int count,
    TextDirection direction,
    double inset,
  ) {
    if (count == 0 || width <= 0) return width / 2;
    final itemWidth = (width - inset * 2) / count;
    if (itemWidth <= 0) return width / 2;
    final clamped = slot.clamp(0.0, count.toDouble());
    final x = direction == TextDirection.rtl
        ? width - inset - clamped * itemWidth
        : inset + clamped * itemWidth;
    return x.clamp(0.0, width);
  }

  double _slotVelocity(double dxPerSecond) {
    final count = widget.destinations.length;
    final barBox = _barKey.currentContext?.findRenderObject();
    if (count == 0 || barBox is! RenderBox || !barBox.hasSize) return 0;
    final width = barBox.size.width;
    final itemWidth =
        (width - _contentInset(_isCompact(width, count)) * 2) / count;
    if (itemWidth <= 0) return 0;
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return (direction == TextDirection.rtl ? -dxPerSecond : dxPerSecond) /
        itemWidth;
  }

  static bool _isCompact(double width, int count) =>
      width < 300 || (count > 0 && width / count < 58);

  static double _contentInset(bool compact) => compact ? 6 : 10;

  @override
  Widget build(BuildContext context) {
    final theme = _themeOf(context);
    final scheme = theme.colorScheme;
    final media = MediaQuery.maybeOf(context);
    _reduceMotion = media?.disableAnimations ?? false;
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final textScale = (media?.textScaler ?? TextScaler.noScaling).scale(1);
    final barHeight = (66 + (textScale - 1).clamp(0.0, 1.2) * 12).clamp(
      56.0,
      88.0,
    );
    final count = widget.destinations.length;
    final motion = _reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    _scheduleGeometrySync();

    return Directionality(
      key: const ValueKey('app-liquid-glass-bottom-bar'),
      textDirection: direction,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          _safeArea.left,
          _safeArea.top,
          _safeArea.right,
          _safeArea.bottom + (media?.padding.bottom ?? 0),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: SizedBox(
            key: _barKey,
            width: double.infinity,
            height: barHeight,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final compact = _isCompact(width, count);
                final inset = _contentInset(compact);
                final itemWidth = count == 0
                    ? width
                    : math.max(0.0, (width - inset * 2) / count);
                final radius = barHeight / 2;
                final lensHeight = math.max(28.0, barHeight - 10);
                final lensWidth = count == 0
                    ? 10.0
                    : math.max(10.0, itemWidth * 0.9);
                final lensX = _slotToX(
                  _lensSlot,
                  width,
                  count,
                  direction,
                  inset,
                );
                final texture = _background?.texture;
                final shader = _shader;

                final glass = Stack(
                  fit: StackFit.expand,
                  children: [
                    if (texture != null &&
                        shader != null &&
                        _background != null)
                      CustomPaint(
                        painter: LiquidGlassShaderPainter(
                          shader: shader,
                          texture: texture,
                          sampleOrigin: _background!.sampleOrigin,
                          sampleScale: _background!.sampleScale,
                          cornerRadius: radius,
                          lensCenter: Offset(lensX, barHeight / 2),
                          lensRadius: lensWidth * 0.62,
                          tint: scheme.surface.withValues(alpha: 0.46),
                          accent: scheme.primary,
                          specular: 0.34,
                        ),
                      )
                    else
                      LiquidGlassFallback(
                        radius: radius,
                        topColor: Color.alphaBlend(
                          Colors.white.withValues(alpha: 0.16),
                          scheme.surface.withValues(alpha: 0.82),
                        ),
                        bottomColor: scheme.surfaceContainerHigh.withValues(
                          alpha: 0.88,
                        ),
                      ),
                    if (count > 0)
                      Positioned(
                        key: const ValueKey('app-liquid-glass-selection-lens'),
                        left: lensX - lensWidth / 2,
                        top: (barHeight - lensHeight) / 2,
                        width: lensWidth,
                        height: lensHeight,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                lensHeight / 2,
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.16),
                                  scheme.primary.withValues(alpha: 0.10),
                                ],
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.22),
                                width: 0.8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: 0.10),
                                  blurRadius: 14,
                                  spreadRadius: -6,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(radius),
                            border: Border.all(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.28,
                              ),
                              width: 0.8,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: inset),
                      child: Theme(
                        data: theme,
                        child: Material(
                          type: MaterialType.transparency,
                          child: _buildDestinations(
                            theme: theme,
                            scheme: scheme,
                            compact: compact,
                            motion: motion,
                          ),
                        ),
                      ),
                    ),
                  ],
                );

                final surface = ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Listener(
                    onPointerDown: (_) => _setPressed(true),
                    onPointerUp: (_) => _setPressed(false),
                    onPointerCancel: (_) => _setPressed(false),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      dragStartBehavior: DragStartBehavior.down,
                      onHorizontalDragStart: _onDragStart,
                      onHorizontalDragUpdate: _onDragUpdate,
                      onHorizontalDragEnd: _onDragEnd,
                      onHorizontalDragCancel: _onDragCancel,
                      child: glass,
                    ),
                  ),
                );

                final lift = _lift.value;
                return Transform.translate(
                  offset: Offset(0, -4 * lift),
                  child: Transform.scale(
                    scale: 1 + 0.022 * lift,
                    alignment: Alignment.bottomCenter,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(radius),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: 0.16 + 0.06 * lift,
                            ),
                            blurRadius: 24 + 8 * lift,
                            offset: Offset(0, 10 + 2 * lift),
                            spreadRadius: -6,
                          ),
                          BoxShadow(
                            color: scheme.primary.withValues(alpha: 0.06),
                            blurRadius: 30,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: surface,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDestinations({
    required ThemeData theme,
    required ColorScheme scheme,
    required bool compact,
    required Duration motion,
  }) {
    final count = widget.destinations.length;
    if (count == 0) return const SizedBox.shrink();
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: ui.SemanticsRole.tabBar,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < count; index++)
            Expanded(
              child: _GlassDestinationButton(
                destination: widget.destinations[index],
                selected: index == widget.selectedIndex,
                compact: compact,
                motion: motion,
                iconColor: scheme.onSurfaceVariant,
                selectedIconColor: scheme.primary,
                labelColor: scheme.onSurfaceVariant,
                selectedLabelColor: scheme.onSurface,
                focusColor: scheme.primary.withValues(alpha: 0.12),
                hoverColor: scheme.onSurface.withValues(alpha: 0.06),
                labelStyle: theme.textTheme.labelSmall,
                onActivate: () => _activate(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _GlassDestinationButton extends StatelessWidget {
  const _GlassDestinationButton({
    required this.destination,
    required this.selected,
    required this.compact,
    required this.motion,
    required this.iconColor,
    required this.selectedIconColor,
    required this.labelColor,
    required this.selectedLabelColor,
    required this.focusColor,
    required this.hoverColor,
    required this.labelStyle,
    required this.onActivate,
  });

  final AppDestination destination;
  final bool selected;
  final bool compact;
  final Duration motion;
  final Color iconColor;
  final Color selectedIconColor;
  final Color labelColor;
  final Color selectedLabelColor;
  final Color focusColor;
  final Color hoverColor;
  final TextStyle? labelStyle;
  final VoidCallback onActivate;

  @override
  Widget build(BuildContext context) {
    final style = labelStyle ?? const TextStyle(fontSize: 11);
    final labelColor = selected ? selectedLabelColor : this.labelColor;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: destination.label,
      onTap: onActivate,
      role: ui.SemanticsRole.tab,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onActivate,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(22),
        focusColor: focusColor,
        hoverColor: hoverColor,
        highlightColor: focusColor,
        excludeFromSemantics: true,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 2 : 4,
            vertical: 8,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: selected ? 1.14 : 1,
                duration: motion,
                curve: Curves.easeOutCubic,
                child: Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: compact ? 20 : 22,
                  color: selected ? selectedIconColor : iconColor,
                ),
              ),
              if (!compact) ...[
                const SizedBox(height: 3),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      destination.label,
                      maxLines: 1,
                      softWrap: false,
                      style: style.copyWith(
                        color: labelColor,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

ThemeData _themeOf(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<Theme>() == null) {
    return ThemeData(useMaterial3: true);
  }
  return Theme.of(context);
}
