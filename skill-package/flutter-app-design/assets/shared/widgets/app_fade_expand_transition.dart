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
              ignoring: !widget.visible && opacity == 0.0,
              child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
