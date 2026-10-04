import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A Material capacity indicator displaying usage along a single circular arc.
///
/// It renders only the highlighted arc of current usage without a full background ring.
/// The center displays the occupancy percentage and an optional title.
/// Colors strictly follow the Material [ColorScheme] hierarchy:
/// - [ColorScheme.primary], [ColorScheme.secondary], and [ColorScheme.tertiary]
///   for capacity level tiers (or primary default).
/// - The center plate is transparent unless [containerColor] is supplied.
class AppCircularCapacityIndicator extends StatefulWidget {
  const AppCircularCapacityIndicator({
    super.key,
    required this.progress,
    this.title,
    this.semanticsLabel,
    this.size = 160.0,
    this.strokeWidth = 12.0,
    this.duration = const Duration(milliseconds: 500),
    this.curve = Curves.easeOutCubic,
    this.color,
    this.containerColor,
    this.titleColor,
    this.textColor,
  }) : assert(size > 0, 'size must be positive'),
       assert(strokeWidth > 0, 'strokeWidth must be positive');

  /// The capacity progress value between `0.0` and `1.0`.
  final double progress;

  /// Optional title displayed below the percentage text.
  final String? title;

  /// Optional accessibility label overriding the default semantics.
  final String? semanticsLabel;

  /// Diameter of the circular capacity indicator.
  final double size;

  /// Thickness of the progress arc stroke.
  final double strokeWidth;

  /// Duration of the progress change animation.
  final Duration duration;

  /// Animation curve when transitioning progress values.
  final Curve curve;

  /// Optional override for the highlighted progress arc color.
  /// When null, colors tier across `primary`, `secondary`, and `tertiary`.
  final Color? color;

  /// Optional override for the center circular container background.
  /// When null, the center stays transparent so the surrounding surface or
  /// content remains visible.
  final Color? containerColor;

  /// Optional override for the title text color.
  /// When null, defaults to [ColorScheme.secondary].
  final Color? titleColor;

  /// Optional override for the percentage text color.
  /// When null, defaults to [ColorScheme.onSurface].
  final Color? textColor;

  @override
  State<AppCircularCapacityIndicator> createState() =>
      _AppCircularCapacityIndicatorState();
}

class _AppCircularCapacityIndicatorState
    extends State<AppCircularCapacityIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _animation;
  late double _currentProgress;

  @override
  void initState() {
    super.initState();
    _currentProgress = widget.progress.clamp(0.0, 1.0);
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = AlwaysStoppedAnimation<double>(_currentProgress);
  }

  @override
  void didUpdateWidget(covariant AppCircularCapacityIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }

    if (oldWidget.progress != widget.progress) {
      final newTarget = widget.progress.clamp(0.0, 1.0);
      final reduceMotion =
          MediaQuery.disableAnimationsOf(context) ||
          widget.duration == Duration.zero;

      if (reduceMotion) {
        _controller.stop();
        _currentProgress = newTarget;
        _animation = AlwaysStoppedAnimation<double>(newTarget);
        setState(() {});
      } else {
        final startVal = _animation.value;
        _animation = Tween<double>(
          begin: startVal,
          end: newTarget,
        ).animate(CurvedAnimation(parent: _controller, curve: widget.curve));
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _resolveArcColor(ColorScheme scheme, double progressValue) {
    if (widget.color != null) return widget.color!;
    if (progressValue >= 0.85) return scheme.tertiary;
    if (progressValue >= 0.65) return scheme.secondary;
    return scheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final clampedTarget = widget.progress.clamp(0.0, 1.0);
    final targetPercent = (clampedTarget * 100).round();

    final label =
        widget.semanticsLabel ??
        (widget.title != null
            ? '${widget.title}: $targetPercent%'
            : '容量占用率: $targetPercent%');

    return Semantics(
      label: label,
      value: '$targetPercent%',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final animatedProgress = _animation.value.clamp(0.0, 1.0);
          final currentPercent = (animatedProgress * 100).round();
          final arcColor = _resolveArcColor(scheme, animatedProgress);
          final plateColor = widget.containerColor ?? Colors.transparent;
          final titleColor = widget.titleColor ?? scheme.secondary;
          final textColor = widget.textColor ?? scheme.onSurface;

          final innerDiameter = math.max(
            0.0,
            widget.size - widget.strokeWidth * 2 - 12.0,
          );

          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _CircularCapacityPainter(
                    progress: animatedProgress,
                    strokeWidth: widget.strokeWidth,
                    color: arcColor,
                  ),
                ),
                Container(
                  width: innerDiameter,
                  height: innerDiameter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: plateColor,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$currentPercent%',
                            key: const ValueKey(
                              'capacity-indicator-percentage',
                            ),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: textColor,
                            ),
                          ),
                          if (widget.title != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              widget.title!,
                              key: const ValueKey('capacity-indicator-title'),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: titleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CircularCapacityPainter extends CustomPainter {
  const _CircularCapacityPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
  });

  final double progress;
  final double strokeWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || strokeWidth <= 0) return;

    final radius = (size.shortestSide - strokeWidth) / 2;
    if (radius <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    const startAngle = -math.pi / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Single circular arc only showing highlighted usage. No background track ring.
    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(covariant _CircularCapacityPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color;
  }
}
