import 'dart:math' as math;

import 'package:flutter/material.dart';

enum AppWavyProgressShape { linear, circular }

/// A Material 3 Expressive wavy progress indicator.
///
/// Determinate and indeterminate values both animate the wave phase while
/// motion is enabled. Reduced motion freezes the phase and keeps value changes
/// painted without continuous movement.
class AppWavyProgressIndicator extends StatefulWidget {
  const AppWavyProgressIndicator.linear({
    super.key,
    this.value,
    this.color,
    this.trackColor,
    this.semanticsLabel,
    this.waveAmplitude = 2.5,
    this.wavelength = 16,
    this.strokeWidth = 4,
    this.linearHeight = 14,
    this.animationDuration = const Duration(milliseconds: 1000),
  }) : shape = AppWavyProgressShape.linear,
       circularSize = 48;

  const AppWavyProgressIndicator.circular({
    super.key,
    this.value,
    this.color,
    this.trackColor,
    this.semanticsLabel,
    this.waveAmplitude = 2.5,
    this.wavelength = 13,
    this.strokeWidth = 4,
    this.circularSize = 48,
    this.animationDuration = const Duration(milliseconds: 1000),
  }) : shape = AppWavyProgressShape.circular,
       linearHeight = 14;

  final AppWavyProgressShape shape;
  final double? value;
  final Color? color;
  final Color? trackColor;
  final String? semanticsLabel;
  final double waveAmplitude;
  final double wavelength;
  final double strokeWidth;
  final double linearHeight;
  final double circularSize;
  final Duration animationDuration;

  @override
  State<AppWavyProgressIndicator> createState() =>
      _AppWavyProgressIndicatorState();
}

class _AppWavyProgressIndicatorState extends State<AppWavyProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phase = AnimationController(
    vsync: this,
    duration: widget.animationDuration,
  );
  bool _motionDisabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant AppWavyProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animationDuration != widget.animationDuration) {
      _phase.duration = widget.animationDuration;
    }
    _syncMotion();
  }

  void _syncMotion() {
    _motionDisabled = MediaQuery.disableAnimationsOf(context);
    if (_motionDisabled) {
      _phase.stop();
    } else {
      if (!_phase.isAnimating) {
        _phase.repeat();
      }
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final indicatorColor = widget.color ?? scheme.primary;
    final indicatorTrackColor =
        widget.trackColor ?? scheme.secondaryContainer.withValues(alpha: .72);
    final progress = widget.value?.clamp(0.0, 1.0);
    final semanticsValue = progress == null
        ? null
        : '${(progress * 100).round()}%';

    final painter = _AppWavyProgressPainter(
      shape: widget.shape,
      progress: progress,
      color: indicatorColor,
      trackColor: indicatorTrackColor,
      waveAmplitude: widget.waveAmplitude,
      wavelength: widget.wavelength,
      strokeWidth: widget.strokeWidth,
      phase: _phase,
      motionDisabled: _motionDisabled,
      textDirection: Directionality.of(context),
    );

    final Widget child;
    if (widget.shape == AppWavyProgressShape.linear) {
      child = SizedBox(
        height: widget.linearHeight,
        width: double.infinity,
        child: CustomPaint(
          key: const ValueKey('app-wavy-linear-progress'),
          painter: painter,
        ),
      );
    } else {
      child = SizedBox.square(
        dimension: widget.circularSize,
        child: CustomPaint(
          key: const ValueKey('app-wavy-circular-progress'),
          painter: painter,
        ),
      );
    }

    return Semantics(
      label: widget.semanticsLabel,
      value: semanticsValue,
      child: child,
    );
  }
}

class _AppWavyProgressPainter extends CustomPainter {
  _AppWavyProgressPainter({
    required this.shape,
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.waveAmplitude,
    required this.wavelength,
    required this.strokeWidth,
    required this.phase,
    required this.motionDisabled,
    required this.textDirection,
  }) : super(repaint: motionDisabled ? null : phase);

  final AppWavyProgressShape shape;
  final double? progress;
  final Color color;
  final Color trackColor;
  final double waveAmplitude;
  final double wavelength;
  final double strokeWidth;
  final Animation<double> phase;
  final bool motionDisabled;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (shape == AppWavyProgressShape.linear) {
      _paintLinear(canvas, size);
    } else {
      _paintCircular(canvas, size);
    }
  }

  void _paintLinear(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final track = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final active = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(strokeWidth / 2, centerY),
      Offset(size.width - strokeWidth / 2, centerY),
      track,
    );

    final currentPhase = motionDisabled ? .18 : phase.value;
    final usableWidth = size.width > strokeWidth
        ? size.width - strokeWidth
        : 0.0;
    final double start;
    final double end;
    if (progress == null) {
      start = -usableWidth * .42 + currentPhase * usableWidth * 1.42;
      end = start + usableWidth * .42;
    } else {
      start = 0;
      end = usableWidth * progress!;
    }
    if (end <= start || usableWidth <= 0) {
      return;
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (textDirection == TextDirection.rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }

    final path = Path();
    final firstX = strokeWidth / 2 + start;
    final lastX = strokeWidth / 2 + end;
    final phaseOffset = currentPhase * math.pi * 2;
    var x = firstX;
    var first = true;
    while (x <= lastX + .01) {
      final waveY =
          centerY +
          math.sin(
                ((x - strokeWidth / 2) / wavelength) * math.pi * 2 +
                    phaseOffset,
              ) *
              waveAmplitude;
      if (first) {
        path.moveTo(x, waveY);
        first = false;
      } else {
        path.lineTo(x, waveY);
      }
      x += 1.25;
    }
    final finalWaveY =
        centerY +
        math.sin(
              ((lastX - strokeWidth / 2) / wavelength) * math.pi * 2 +
                  phaseOffset,
            ) *
            waveAmplitude;
    path.lineTo(lastX, finalWaveY);
    canvas.drawPath(path, active);
    canvas.restore();
  }

  void _paintCircular(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final amplitude = waveAmplitude > 0 ? waveAmplitude : 0.0;
    final radius =
        math.min(size.width, size.height) / 2 - strokeWidth / 2 - amplitude;
    if (radius <= 0) {
      return;
    }

    final track = Paint()
      ..color = trackColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final active = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, track);

    final currentPhase = motionDisabled ? .12 : phase.value;
    final sweep = progress == null ? math.pi * 1.45 : math.pi * 2 * progress!;
    if (sweep <= 0) {
      return;
    }

    final startAngle =
        -math.pi / 2 + (progress == null ? currentPhase * math.pi * 2 : 0);
    final circumference = math.pi * 2 * radius;
    final calculatedWaves = circumference / (wavelength > 1 ? wavelength : 1);
    final waves = calculatedWaves > 3 ? calculatedWaves : 3.0;
    final calculatedSteps = (sweep * radius / 1.25).ceil();
    final steps = calculatedSteps > 48 ? calculatedSteps : 48;
    final path = Path();

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = startAngle + sweep * t;
      final radialPhase = angle * waves + currentPhase * math.pi * 2;
      final r = radius + math.sin(radialPhase) * amplitude;
      final point = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    canvas.drawPath(path, active);
  }

  @override
  bool shouldRepaint(covariant _AppWavyProgressPainter oldDelegate) {
    return shape != oldDelegate.shape ||
        progress != oldDelegate.progress ||
        color != oldDelegate.color ||
        trackColor != oldDelegate.trackColor ||
        waveAmplitude != oldDelegate.waveAmplitude ||
        wavelength != oldDelegate.wavelength ||
        strokeWidth != oldDelegate.strokeWidth ||
        motionDisabled != oldDelegate.motionDisabled ||
        textDirection != oldDelegate.textDirection;
  }
}
