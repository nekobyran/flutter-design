import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';

@immutable
class AppMotionSpec {
  const AppMotionSpec({
    required this.duration,
    required this.curve,
    this.reverseDuration,
    this.reverseCurve,
    this.maxFrameDelta = const Duration(milliseconds: 34),
    this.fixedStep = const Duration(microseconds: 8333),
  });

  final Duration duration;
  final Curve curve;
  final Duration? reverseDuration;
  final Curve? reverseCurve;

  /// Maximum elapsed time consumed by a fixed-step integrator after a long
  /// frame. The analytic Flutter spring path does not require this clamp.
  final Duration maxFrameDelta;

  /// 120 Hz integration quantum for custom/data-driven effects.
  final Duration fixedStep;

  Duration durationFor({required bool reverse, required bool reduceMotion}) {
    if (reduceMotion) return Duration.zero;
    return reverse ? reverseDuration ?? duration : duration;
  }

  Curve curveFor({required bool reverse}) {
    return reverse ? reverseCurve ?? curve : curve;
  }
}

abstract final class AppMotionTokens {
  /// Reveals or covers native material without fading page content.
  static const desktopMaterial = AppMotionSpec(
    duration: Duration(milliseconds: 240),
    curve: Cubic(0.2, 0, 0, 1),
  );

  /// Bounded ease-out used by navigation travel. It starts immediately,
  /// decelerates toward the target, and never overshoots.
  static const navigationMoveCurve = Cubic(0.33, 1, 0.68, 1);

  static const navigationIndicator = AppMotionSpec(
    duration: Duration(milliseconds: 280),
    reverseDuration: Duration(milliseconds: 240),
    curve: navigationMoveCurve,
    reverseCurve: navigationMoveCurve,
  );

  static const navigationContent = AppMotionSpec(
    duration: Duration(milliseconds: 180),
    curve: Cubic(0.2, 0, 0, 1),
  );

  /// Bounded, interruptible sidebar motion. This is intentionally a cubic
  /// transition rather than a spring: selection changes do not carry release
  /// velocity and must never cross the target before settling back.
  static const navigationSidebarOpenDuration = Duration(milliseconds: 192);
  static const navigationSidebarCloseDuration = Duration(milliseconds: 160);

  static const navigationSidebar = AppMotionSpec(
    duration: navigationSidebarOpenDuration,
    reverseDuration: navigationSidebarCloseDuration,
    curve: navigationMoveCurve,
    reverseCurve: navigationMoveCurve,
  );

  /// Column-count reflow in the adaptive grid: every already-visible card
  /// travels to its new slot and re-measures its surface along the way.
  ///
  /// Shares [navigationMoveCurve] deliberately. Collapsing the sidebar changes
  /// the grid's column count, so the two animations run at the same time and
  /// must not read as two different motion personalities. It is longer than the
  /// sidebar's 192/160 ms because the cards travel further than the indicator
  /// does and each one re-measures its width rather than only sliding.
  static const gridReflowDuration = Duration(milliseconds: 260);

  static const gridReflow = AppMotionSpec(
    duration: gridReflowDuration,
    curve: navigationMoveCurve,
  );

  static const connectedModal = AppMotionSpec(
    duration: Duration(milliseconds: 320),
    reverseDuration: Duration(milliseconds: 220),
    curve: Cubic(0.2, 0, 0, 1),
    reverseCurve: Cubic(0.3, 0, 0.8, 0.15),
  );

  static const dockLauncher = AppMotionSpec(
    duration: Duration(milliseconds: 260),
    reverseDuration: Duration(milliseconds: 180),
    curve: Cubic(0.16, 1, 0.3, 1),
    reverseCurve: Cubic(0.3, 0, 0.8, 0.15),
  );

  static const workspaceMorph = AppMotionSpec(
    duration: Duration(milliseconds: 360),
    reverseDuration: Duration(milliseconds: 300),
    curve: Cubic(0.16, 1, 0.3, 1),
    reverseCurve: Cubic(0.32, 0, 0.67, 0),
  );

  static const staggeredContent = AppMotionSpec(
    duration: Duration(milliseconds: 300),
    reverseDuration: Duration(milliseconds: 180),
    curve: Cubic(0.2, 0, 0, 1),
  );

  static const wallpaperCrossfade = AppMotionSpec(
    duration: Duration(milliseconds: 420),
    curve: Cubic(0.2, 0, 0, 1),
  );

  static const detachableTransition = AppMotionSpec(
    duration: Duration(milliseconds: 340),
    reverseDuration: Duration(milliseconds: 280),
    curve: Cubic(0.16, 1, 0.3, 1),
    reverseCurve: Cubic(0.32, 0, 0.67, 0),
  );

  static const criticalSpring = SpringDescription(
    mass: 1,
    stiffness: 420,
    damping: 40.98780306383839,
  );
}

@immutable
class AppMotionChannels {
  const AppMotionChannels({required this.spatial, required this.effects});

  const AppMotionChannels.linked(MorphProgress progress)
    : spatial = progress,
      effects = progress;

  final MorphProgress spatial;
  final MorphProgress effects;
}

@immutable
class MorphProgress {
  const MorphProgress({required this.value, this.velocity = 0});

  final double value;
  final double velocity;

  double get clamped => value.clamp(0.0, 1.0);

  double lerp(double begin, double end) => begin + (end - begin) * clamped;

  Offset lerpOffset(Offset begin, Offset end) {
    return Offset(lerp(begin.dx, end.dx), lerp(begin.dy, end.dy));
  }

  Size lerpSize(Size begin, Size end) {
    return Size(lerp(begin.width, end.width), lerp(begin.height, end.height));
  }

  double get opacity => clamped;
  double lerpRadius(double begin, double end) => lerp(begin, end);
  double lerpBlur(double begin, double end) => lerp(begin, end);
  double lerpShadow(double begin, double end) => lerp(begin, end);
  double lerpScale(double begin, double end) => lerp(begin, end);
  double lerpClickExtent(double begin, double end) => lerp(begin, end);

  MorphProgress retarget(double target) {
    return MorphProgress(value: clamped, velocity: 0);
  }
}

/// Shared interruptible animation owner. Pages request a target; they do not
/// own ad-hoc AnimationControllers.
class AppMotionController extends ChangeNotifier {
  AppMotionController({
    required TickerProvider vsync,
    required this.spec,
    double initialValue = 0,
    bool reduceMotion = false,
  }) : _controller = AnimationController(
         vsync: vsync,
         value: initialValue.clamp(0.0, 1.0),
       ) {
    _reduceMotion = reduceMotion;
    _target = initialValue.clamp(0.0, 1.0);
    _controller.addListener(notifyListeners);
  }

  final AppMotionSpec spec;
  final AnimationController _controller;
  bool _reduceMotion = false;
  double _target = 0;

  TickerFuture? _activeTicker;

  double get value => _controller.value;
  double get velocity => _controller.velocity;
  bool get isAnimating => _controller.isAnimating;
  MorphProgress get progress => MorphProgress(value: value, velocity: velocity);
  AppMotionChannels get channels => AppMotionChannels.linked(progress);

  bool get reduceMotion => _reduceMotion;

  set reduceMotion(bool value) {
    if (_reduceMotion == value) return;
    _reduceMotion = value;
    if (value && isAnimating) {
      _controller.stop(canceled: false);
      _controller.value = _target;
    }
  }

  Future<void> animateTo(double target) async {
    final resolvedTarget = target.clamp(0.0, 1.0);
    _target = resolvedTarget;
    if (_reduceMotion) {
      _controller.stop(canceled: false);
      _controller.value = resolvedTarget;
      return;
    }

    final reversing = resolvedTarget < value;
    _activeTicker = _controller.animateTo(
      resolvedTarget,
      duration: spec.durationFor(reverse: reversing, reduceMotion: false),
      curve: spec.curveFor(reverse: reversing),
    );

    try {
      await _activeTicker!.orCancel;
    } on TickerCanceled {
      // Retargeting is expected and keeps the currently visible progress.
    }
  }

  /// Retarget a visible transition from its current value with the same
  /// bounded cubic spec. No prior velocity is retained across the endpoint.
  Future<void> retarget(double target) => animateTo(target);

  void jumpTo(double target) {
    _controller.stop(canceled: false);
    _target = target.clamp(0.0, 1.0);
    _controller.value = _target;
  }

  Future<void> whenSettled() async {
    final active = _activeTicker;
    if (active == null || !isAnimating) return;
    try {
      await active.orCancel;
    } on TickerCanceled {
      // A caller may immediately wait again after a retarget.
    }
  }

  @override
  void dispose() {
    _controller.removeListener(notifyListeners);
    _controller.dispose();
    super.dispose();
  }
}

@immutable
class AppMotionStepState {
  const AppMotionStepState({
    required this.value,
    required this.velocity,
    required this.consumed,
    required this.steps,
  });

  final double value;
  final double velocity;
  final Duration consumed;
  final int steps;
}

/// Fixed-step critical-damping integrator for custom effects that cannot use
/// Flutter's analytic [SpringSimulation]. It caps a long frame before stepping.
abstract final class AppMotionStepper {
  static AppMotionStepState advance({
    required AppMotionSpec spec,
    required double value,
    required double velocity,
    required double target,
    required Duration elapsed,
    double stiffness = 420,
  }) {
    final cappedMicros = math.min(
      elapsed.inMicroseconds,
      spec.maxFrameDelta.inMicroseconds,
    );
    if (cappedMicros <= 0) {
      return AppMotionStepState(
        value: value,
        velocity: velocity,
        consumed: Duration.zero,
        steps: 0,
      );
    }

    var remainingMicros = cappedMicros;
    var currentValue = value;
    var currentVelocity = velocity;
    var steps = 0;
    final criticalDamping = 2 * math.sqrt(stiffness);

    while (remainingMicros > 0) {
      final stepMicros = math.min(
        remainingMicros,
        spec.fixedStep.inMicroseconds,
      );
      final dt = stepMicros / Duration.microsecondsPerSecond;
      final acceleration =
          stiffness * (target - currentValue) -
          criticalDamping * currentVelocity;
      currentVelocity += acceleration * dt;
      final nextValue = currentValue + currentVelocity * dt;
      final crossedTarget =
          (target - currentValue) == 0 ||
          (target - currentValue).sign != (target - nextValue).sign;
      if (crossedTarget) {
        currentValue = target;
        currentVelocity = 0;
      } else {
        currentValue = nextValue;
      }
      remainingMicros -= stepMicros;
      steps += 1;
    }

    return AppMotionStepState(
      value: currentValue,
      velocity: currentVelocity,
      consumed: Duration(microseconds: cappedMicros),
      steps: steps,
    );
  }
}
