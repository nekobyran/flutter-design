import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A reusable fade and height expand/collapse transition widget.
///
/// Features:
/// - Target child does not scale to zero ([ScaleTransition] is not used).
/// - On expand, height extends downward from zero while fading in.
/// - On collapse, retains an observable fade-out before collapsing height.
/// - Respects reduced motion settings by snapping immediately to the final state.
/// - Allows injecting custom [duration], [reverseDuration], [curve], and [reverseCurve].
class AppFadeExpandTransition extends StatefulWidget {
  const AppFadeExpandTransition({
    super.key,
    required this.visible,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
    this.reverseDuration = const Duration(milliseconds: 180),
    this.curve = Curves.easeOutCubic,
    this.reverseCurve = Curves.easeInCubic,
    this.alignment = Alignment.topCenter,
    this.clipBehavior = Clip.hardEdge,
    this.maintainState = true,
    this.animateOnMount = false,
    this.onDismissed,
    this.onCompleted,
  });

  /// Whether the child should be expanded and visible.
  final bool visible;

  /// The child widget to be animated.
  final Widget child;

  /// The forward expand animation duration.
  final Duration duration;

  /// The reverse collapse animation duration.
  final Duration? reverseDuration;

  /// The curve for the forward expand animation.
  final Curve curve;

  /// The curve for the reverse collapse animation.
  final Curve? reverseCurve;

  /// The alignment for height factor alignment. Defaults to [Alignment.topCenter],
  /// causing the child's height to expand downward from the top.
  final AlignmentGeometry alignment;

  /// Clip behavior applied when the height factor is less than 1.0.
  final Clip clipBehavior;

  /// Whether to maintain the child's state when completely dismissed.
  final bool maintainState;

  /// Whether an initially visible child should animate from collapsed to open.
  ///
  /// This is intended for overlays whose transition widget is created only
  /// after the user opens them. A normal always-mounted transition must keep
  /// its final state on first build.
  final bool animateOnMount;

  /// Callback invoked when the collapse animation completes.
  final VoidCallback? onDismissed;

  /// Callback invoked when the expand animation completes.
  final VoidCallback? onCompleted;

  @override
  State<AppFadeExpandTransition> createState() =>
      AppFadeExpandTransitionState();
}

class AppFadeExpandTransitionState extends State<AppFadeExpandTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  double get currentHeightFactor => _computeHeightFactor(_controller.value);
  double get currentOpacity => _computeOpacity(_controller.value);
  AnimationController get controller => _controller;

  @override
  void initState() {
    super.initState();
    final animateOnMount = widget.visible && widget.animateOnMount;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      reverseDuration: widget.reverseDuration ?? widget.duration,
      value: animateOnMount ? 0.0 : (widget.visible ? 1.0 : 0.0),
    );
    _controller.addStatusListener(_handleStatusChanged);
    if (animateOnMount) {
      _controller.forward();
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      widget.onDismissed?.call();
    } else if (status == AnimationStatus.completed) {
      widget.onCompleted?.call();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      final target = widget.visible ? 1.0 : 0.0;
      if (_controller.value != target) {
        _controller.value = target;
      }
    }
  }

  @override
  void didUpdateWidget(covariant AppFadeExpandTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.reverseDuration != oldWidget.reverseDuration) {
      _controller.reverseDuration = widget.reverseDuration ?? widget.duration;
    }
    if (widget.visible != oldWidget.visible) {
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        _controller.value = widget.visible ? 1.0 : 0.0;
        if (!widget.visible) {
          widget.onDismissed?.call();
        } else {
          widget.onCompleted?.call();
        }
      } else {
        if (widget.visible) {
          _controller.forward();
        } else {
          _controller.reverse();
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  bool get _isReversing =>
      _controller.status == AnimationStatus.reverse ||
      (!widget.visible && _controller.value < 1.0);

  double _computeHeightFactor(double t) {
    if (_isReversing) {
      final reverseCurve = widget.reverseCurve ?? Curves.easeInCubic;
      // Retain full height in the early stage of collapse while opacity fades out,
      // then collapse height down to 0 in [0.0, 0.70].
      final rawHeightT = (t / 0.70).clamp(0.0, 1.0);
      return reverseCurve.transform(rawHeightT);
    } else {
      return widget.curve.transform(t.clamp(0.0, 1.0));
    }
  }

  double _computeOpacity(double t) {
    if (_isReversing) {
      final reverseCurve = widget.reverseCurve ?? Curves.easeInCubic;
      // Opacity fades out in [0.40, 1.0] while height remains fully or mostly open.
      final rawFadeT = ((t - 0.40) / 0.60).clamp(0.0, 1.0);
      return reverseCurve.transform(rawFadeT);
    } else {
      return Curves.easeOut.transform(t.clamp(0.0, 1.0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (reduceMotion) {
      if (!widget.visible) {
        if (!widget.maintainState) {
          return const SizedBox.shrink();
        }
        return ClipRect(
          clipBehavior: widget.clipBehavior,
          child: Align(
            alignment: widget.alignment,
            heightFactor: 0.0,
            child: const SizedBox.shrink(),
          ),
        );
      }
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final heightFactor = _computeHeightFactor(t);
        final opacity = _computeOpacity(t);

        if (_controller.isDismissed && !widget.visible) {
          if (!widget.maintainState) {
            return const SizedBox.shrink();
          }
          return ClipRect(
            clipBehavior: widget.clipBehavior,
            child: Align(
              alignment: widget.alignment,
              heightFactor: 0.0,
              child: const SizedBox.shrink(),
            ),
          );
        }

        return ClipRect(
          clipBehavior: widget.clipBehavior,
          child: Align(
            alignment: widget.alignment,
            heightFactor: heightFactor.clamp(0.0, 1.0),
            child: IgnorePointer(
              ignoring: opacity == 0.0,
              child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// A transition widget that morphs a card's [Rect] from a source trigger [Rect]
/// to a destination menu [Rect] using [RectTween] and clipping with constant
/// micro-rounded corners.
///
/// Features:
/// - Surface [Material] with customizable color, border, elevation, and border radius.
/// - Fixed-extent child that maintains target dimensions without reflow during animation.
/// - Geometric reveal achieved strictly via clip, translation, and constant corner radius.
/// - Exposes [currentRect], [currentProgress], and [currentBorderRadius] on its state.
/// - Respects reduced motion settings by snapping immediately to the final state.
class AppCardMorphRevealTransition extends StatefulWidget {
  const AppCardMorphRevealTransition({
    super.key,
    required this.visible,
    this.child,
    this.builder,
    this.rectTween,
    this.beginRect,
    this.endRect,
    this.duration = const Duration(milliseconds: 200),
    this.reverseDuration = const Duration(milliseconds: 180),
    this.curve = Curves.easeOutCubic,
    this.reverseCurve = Curves.easeInCubic,
    this.color,
    this.surfaceTintColor,
    this.elevation = 3.0,
    this.elevationTween,
    this.border,
    this.borderRadius = 3.0,
    this.clipBehavior = Clip.antiAlias,
    this.maintainState = true,
    this.animateOnMount = false,
    this.onDismissed,
    this.onCompleted,
    this.surfaceKey,
  }) : assert(
         child != null || builder != null,
         'Either child or builder must be provided to AppCardMorphRevealTransition',
       );

  /// Whether the card should be expanded and visible.
  final bool visible;

  /// The child widget to be animated with fixed target extent.
  final Widget? child;

  /// Optional builder that receives the current animated progress [0.0, 1.0].
  final Widget Function(BuildContext context, double progress)? builder;

  /// The [RectTween] defining the morph from source to destination.
  final RectTween? rectTween;

  /// Optional begin rect if [rectTween] is not provided.
  final Rect? beginRect;

  /// Optional end rect if [rectTween] is not provided.
  final Rect? endRect;

  /// The forward expand animation duration.
  final Duration duration;

  /// The reverse collapse animation duration.
  final Duration? reverseDuration;

  /// The curve for the forward expand animation.
  final Curve curve;

  /// The curve for the reverse collapse animation.
  final Curve? reverseCurve;

  /// Surface background color.
  final Color? color;

  /// Surface tint color.
  final Color? surfaceTintColor;

  /// Elevation of the surface card.
  final double elevation;

  /// Optional elevation ramp for the morph.
  ///
  /// When provided, the surface elevation follows the animation progress instead
  /// of staying at [elevation]. This keeps the card visually identical to a
  /// flat source card at the beginning of the expand and to the elevated
  /// destination card at the end.
  final Tween<double>? elevationTween;

  /// Optional border side for the card surface.
  final BorderSide? border;

  /// Corner radius for the card surface. Clamped to a maximum of 4dp, defaults to 3dp.
  final double borderRadius;

  /// Clip behavior applied to the morphing surface.
  final Clip clipBehavior;

  /// Whether to maintain the child's state when completely dismissed.
  final bool maintainState;

  /// Whether an initially visible child should animate from collapsed to open.
  final bool animateOnMount;

  /// Callback invoked when the collapse animation completes.
  final VoidCallback? onDismissed;

  /// Callback invoked when the expand animation completes.
  final VoidCallback? onCompleted;

  /// Optional key for the internal surface [Material] widget.
  final Key? surfaceKey;

  @override
  State<AppCardMorphRevealTransition> createState() =>
      AppCardMorphRevealTransitionState();
}

class AppCardMorphRevealTransitionState
    extends State<AppCardMorphRevealTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  AnimationController get controller => _controller;

  RectTween get effectiveRectTween =>
      widget.rectTween ??
      RectTween(
        begin: widget.beginRect ?? Rect.zero,
        end: widget.endRect ?? Rect.zero,
      );

  BorderRadius get currentBorderRadius =>
      BorderRadius.circular(widget.borderRadius.clamp(0.0, 4.0));

  double get currentProgress => _computeProgress(_controller.value);

  Rect get currentRect => _computeRect(currentProgress);

  Rect _computeRect(double progress) {
    return effectiveRectTween.lerp(progress) ?? Rect.zero;
  }

  bool get _isReversing =>
      _controller.status == AnimationStatus.reverse ||
      (!widget.visible && _controller.value < 1.0);

  double _computeProgress(double t) {
    if (_isReversing) {
      final reverseCurve = widget.reverseCurve ?? Curves.easeInCubic;
      return reverseCurve.transform(t.clamp(0.0, 1.0));
    } else {
      return widget.curve.transform(t.clamp(0.0, 1.0));
    }
  }

  @override
  void initState() {
    super.initState();
    final animateOnMount = widget.visible && widget.animateOnMount;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      reverseDuration: widget.reverseDuration ?? widget.duration,
      value: animateOnMount ? 0.0 : (widget.visible ? 1.0 : 0.0),
    );
    _controller.addStatusListener(_handleStatusChanged);
    if (animateOnMount) {
      _controller.forward();
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      widget.onDismissed?.call();
    } else if (status == AnimationStatus.completed) {
      widget.onCompleted?.call();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      final target = widget.visible ? 1.0 : 0.0;
      if (_controller.value != target) {
        _controller.value = target;
      }
    }
  }

  @override
  void didUpdateWidget(covariant AppCardMorphRevealTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.reverseDuration != oldWidget.reverseDuration) {
      _controller.reverseDuration = widget.reverseDuration ?? widget.duration;
    }
    if (widget.visible != oldWidget.visible) {
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (reduceMotion) {
        _controller.value = widget.visible ? 1.0 : 0.0;
        if (!widget.visible) {
          widget.onDismissed?.call();
        } else {
          widget.onCompleted?.call();
        }
      } else {
        if (widget.visible) {
          _controller.forward();
        } else {
          _controller.reverse();
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  Widget _buildContent(BuildContext context, double progress) {
    final current = _computeRect(progress);
    final end = effectiveRectTween.end ?? current;
    final canvas = current.expandToInclude(end);
    final resolvedChild = widget.builder != null
        ? widget.builder!(context, progress)
        : widget.child!;

    return SizedBox(
      width: math.max(0.0, canvas.right),
      height: math.max(0.0, canvas.bottom),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: current.left,
            top: current.top,
            width: current.width,
            height: current.height,
            child: Material(
              key: widget.surfaceKey,
              color: widget.color,
              surfaceTintColor: widget.surfaceTintColor,
              elevation:
                  widget.elevationTween?.transform(progress) ??
                  widget.elevation,
              clipBehavior: widget.clipBehavior,
              shape: RoundedRectangleBorder(
                borderRadius: currentBorderRadius,
                side: widget.border ?? BorderSide.none,
              ),
              child: OverflowBox(
                minWidth: end.width,
                maxWidth: end.width,
                minHeight: end.height,
                maxHeight: end.height,
                alignment: Alignment.topLeft,
                child: Transform.translate(
                  offset: Offset(
                    end.left - current.left,
                    end.top - current.top,
                  ),
                  child: SizedBox(
                    width: end.width,
                    height: end.height,
                    child: resolvedChild,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final reduceMotion =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        final hidden =
            !widget.visible && (reduceMotion || _controller.isDismissed);
        if (hidden) {
          if (!widget.maintainState) {
            return const SizedBox.shrink();
          }
          return Offstage(offstage: true, child: _buildContent(context, 0.0));
        }
        final progress = reduceMotion
            ? 1.0
            : _computeProgress(_controller.value);
        return Offstage(
          offstage: false,
          child: _buildContent(context, progress),
        );
      },
    );
  }
}

/// A staggered fade reveal component for menu items.
///
/// Features:
/// - Items fade in progressively based on distance from [anchorIndex].
/// - Closest items appear first.
/// - At progress 0: selected item ([anchorIndex]) has opacity 1.0, others have 0.0.
/// - At progress 1: all items have opacity 1.0.
/// - Strictly reversible during close animations.
class AppStaggeredFadeReveal extends StatelessWidget {
  const AppStaggeredFadeReveal({
    super.key,
    required this.progress,
    required this.itemCount,
    required this.anchorIndex,
    required this.itemBuilder,
  });

  /// The animation progress from 0.0 to 1.0.
  final double progress;

  /// The total number of items.
  final int itemCount;

  /// The anchor (selected) item index.
  final int anchorIndex;

  /// Builder for each item receiving [context], [index], and calculated [opacity].
  final Widget Function(BuildContext context, int index, double opacity)
  itemBuilder;

  /// Calculates the staggered opacity of an item at [index] given [progress],
  /// [anchorIndex], and [itemCount].
  static double computeOpacity({
    required double progress,
    required int index,
    required int anchorIndex,
    required int itemCount,
  }) {
    final clampedProgress = progress.clamp(0.0, 1.0);
    if (clampedProgress <= 0.0) {
      return index == anchorIndex ? 1.0 : 0.0;
    }
    if (clampedProgress >= 1.0) {
      return 1.0;
    }
    if (index == anchorIndex) {
      return 1.0;
    }

    final distance = (index - anchorIndex).abs();
    final maxDistance = math.max(1, itemCount - 1);
    final delayStep = 0.45 / maxDistance;
    final start = ((distance - 1) * delayStep).clamp(0.0, 0.6);
    const window = 0.4;
    final end = (start + window).clamp(0.0, 1.0);

    if (clampedProgress <= start) return 0.0;
    if (clampedProgress >= end) return 1.0;
    return ((clampedProgress - start) / (end - start)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(itemCount, (index) {
        final opacity = computeOpacity(
          progress: progress,
          index: index,
          anchorIndex: anchorIndex,
          itemCount: itemCount,
        );
        final interactive = opacity > 0.0;
        return IgnorePointer(
          ignoring: !interactive,
          child: ExcludeSemantics(
            excluding: !interactive,
            child: Opacity(
              opacity: opacity,
              child: itemBuilder(context, index, opacity),
            ),
          ),
        );
      }),
    );
  }
}
