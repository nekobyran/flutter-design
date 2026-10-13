import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

const appMotionEffectsStiffness = 400.0;

/// The three physical spring regimes, using Flutter's analytic simulation.
enum AppMotionDamping {
  underdamped(0.65),
  critical(1),
  overdamped(1.5);

  const AppMotionDamping(this.ratio);
  final double ratio;

  SpringDescription spring({double stiffness = appMotionEffectsStiffness}) =>
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: stiffness,
        ratio: ratio,
      );
}

/// Targets and measured values for composable paint effects.
/// Offset uses logical pixels; rotation uses radians. Scale 1 is natural size.
@immutable
class AppMotionValues {
  const AppMotionValues({
    this.opacity = 1,
    this.offset = Offset.zero,
    this.borderRadius = 0,
    this.scale = 1,
    this.rotation = 0,
  });

  final double opacity;
  final Offset offset;
  final double borderRadius;
  final double scale;
  final double rotation;

  bool matches(AppMotionValues other) =>
      opacity == other.opacity &&
      offset == other.offset &&
      borderRadius == other.borderRadius &&
      scale == other.scale &&
      rotation == other.rotation;

  List<double> get _channels => [
    opacity,
    offset.dx,
    offset.dy,
    borderRadius,
    scale,
    rotation,
  ];

  factory AppMotionValues._from(List<double> channels) => AppMotionValues(
    opacity: channels[0],
    offset: Offset(channels[1], channels[2]),
    borderRadius: channels[3],
    scale: channels[4],
    rotation: channels[5],
  );
}

/// Carries each effect's current position AND velocity into a new target.
/// Own one controller per mounted effect and dispose it with its owner.
class AppMotionEffectController extends ChangeNotifier {
  AppMotionEffectController({
    required TickerProvider vsync,
    AppMotionValues initialValues = const AppMotionValues(),
    bool reduceMotion = false,
  }) : _target = initialValues,
       _channels = [
         for (final value in initialValues._channels)
           AnimationController.unbounded(vsync: vsync, value: value),
       ] {
    _reduceMotion = reduceMotion;
    for (final channel in _channels) {
      channel.addListener(notifyListeners);
    }
  }

  final List<AnimationController> _channels;
  AppMotionValues _target;
  bool _reduceMotion = false;

  AppMotionValues get value =>
      AppMotionValues._from([for (final channel in _channels) channel.value]);
  AppMotionValues get velocity => AppMotionValues._from([
    for (final channel in _channels) channel.velocity,
  ]);
  AppMotionValues get target => _target;
  bool get isAnimating => _channels.any((channel) => channel.isAnimating);

  bool get reduceMotion => _reduceMotion;
  set reduceMotion(bool value) {
    if (value == _reduceMotion) return;
    _reduceMotion = value;
    if (value) jumpTo(_target);
  }

  Future<void> animateTo(
    AppMotionValues target, {
    AppMotionDamping damping = AppMotionDamping.critical,
    double stiffness = appMotionEffectsStiffness,
  }) async {
    _target = target;
    if (_reduceMotion) {
      jumpTo(target);
      return;
    }
    final endpoints = target._channels;
    final spring = damping.spring(stiffness: stiffness);
    await Future.wait([
      for (var index = 0; index < _channels.length; index++)
        _animateChannel(_channels[index], endpoints[index], spring),
    ]);
  }

  Future<void> _animateChannel(
    AnimationController channel,
    double target,
    SpringDescription spring,
  ) async {
    final position = channel.value;
    final speed = channel.velocity;
    try {
      await channel
          .animateWith(
            SpringSimulation(
              spring,
              position,
              target,
              speed,
              tolerance: const Tolerance(distance: 0.0001, velocity: 0.0001),
              snapToEnd: true,
            ),
          )
          .orCancel;
    } on TickerCanceled {
      // A new target or disposal cancels the previous simulation normally.
    }
  }

  void jumpTo(AppMotionValues target) {
    _target = target;
    final endpoints = target._channels;
    for (var index = 0; index < _channels.length; index++) {
      _channels[index].value = endpoints[index];
    }
  }

  @override
  void dispose() {
    for (final channel in _channels) {
      channel.removeListener(notifyListeners);
      channel.dispose();
    }
    super.dispose();
  }
}

/// Apply fade, move, radius, scale and rotation to any existing component.
/// Rebuild with a new [target] to redirect without replacing the child/state.
/// The effects change painting and hit testing, not the child's layout size.
class AppMotionEffects extends StatefulWidget {
  const AppMotionEffects({
    super.key,
    required this.child,
    this.target = const AppMotionValues(),
    this.initialValues,
    this.damping = AppMotionDamping.critical,
    this.stiffness = appMotionEffectsStiffness,
    this.alignment = Alignment.center,
  }) : controller = null;

  const AppMotionEffects.controlled({
    super.key,
    required AppMotionEffectController this.controller,
    required this.child,
    this.alignment = Alignment.center,
  }) : target = null,
       initialValues = null,
       damping = AppMotionDamping.critical,
       stiffness = appMotionEffectsStiffness;

  final Widget child;
  final AppMotionValues? target;
  final AppMotionValues? initialValues;
  final AppMotionEffectController? controller;
  final AppMotionDamping damping;
  final double stiffness;
  final AlignmentGeometry alignment;

  @override
  State<AppMotionEffects> createState() => _AppMotionEffectsState();
}

class _AppMotionEffectsState extends State<AppMotionEffects>
    with TickerProviderStateMixin {
  late AppMotionEffectController _controller;
  bool _firstDependencies = true;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? _createController();
  }

  AppMotionEffectController _createController() => AppMotionEffectController(
    vsync: this,
    initialValues: widget.initialValues ?? widget.target!,
  );

  void _animateTarget() {
    _controller.animateTo(
      widget.target!,
      damping: widget.damping,
      stiffness: widget.stiffness,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_firstDependencies) {
      _firstDependencies = false;
      if (widget.target != null && !_controller.value.matches(widget.target!)) {
        _animateTarget();
      }
    }
  }

  @override
  void didUpdateWidget(AppMotionEffects oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? _createController();
      _controller.reduceMotion = MediaQuery.disableAnimationsOf(context);
    }
    if (widget.target != null &&
        (oldWidget.target == null ||
            !widget.target!.matches(oldWidget.target!) ||
            widget.damping != oldWidget.damping ||
            widget.stiffness != oldWidget.stiffness)) {
      _animateTarget();
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final values = _controller.value;
      final opacity = values.opacity.clamp(0.0, 1.0);
      return IgnorePointer(
        ignoring: opacity == 0,
        child: Transform.translate(
          offset: values.offset,
          child: Transform.rotate(
            angle: values.rotation,
            alignment: widget.alignment,
            child: Transform.scale(
              scale: math.max(0, values.scale),
              alignment: widget.alignment,
              child: Opacity(
                opacity: opacity,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    math.max(0, values.borderRadius),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
