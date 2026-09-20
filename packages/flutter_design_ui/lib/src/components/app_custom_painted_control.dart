import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/fd_surface_theme.dart';

/// A small, intentionally self-painted status control.
///
/// Use this only when the visual language has no Material equivalent. It keeps
/// semantics, bounded paint cost and deterministic geometry instead of becoming
/// a decorative canvas island.
class AppCustomPaintedSignalControl extends StatelessWidget {
  const AppCustomPaintedSignalControl({
    super.key,
    required this.progress,
    required this.label,
    required this.valueLabel,
  });

  final double progress;
  final String label;
  final String valueLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clampedProgress = progress.clamp(0.0, 1.0).toDouble();
    final surfaces = FdSurfaceTheme.of(context);
    return Semantics(
      excludeSemantics: true,
      label: label,
      value: valueLabel,
      child: RepaintBoundary(
        child: CustomPaint(
          key: const ValueKey('custom-painted-control-canvas'),
          painter: _SignalControlPainter(
            progress: clampedProgress,
            colors: theme.colorScheme,
            surfaces: surfaces,
          ),
          child: SizedBox(
            width: 176,
            height: 112,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(clampedProgress * 100).round()}%',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignalControlPainter extends CustomPainter {
  const _SignalControlPainter({
    required this.progress,
    required this.colors,
    required this.surfaces,
  });

  final double progress;
  final ColorScheme colors;
  final FdSurfaceTheme surfaces;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = BorderRadius.circular(28).toRRect(rect.deflate(1));
    final surfacePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [surfaces.containerHigh, surfaces.containerLow],
      ).createShader(rect);
    canvas.drawRRect(radius, surfacePaint);

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = colors.outlineVariant.withValues(alpha: 0.70);
    canvas.drawRRect(radius, outline);

    final center = Offset(size.width / 2, size.height / 2 + 2);
    final arcRect = Rect.fromCircle(center: center, radius: 42);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = colors.onSurface.withValues(alpha: 0.12);
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = colors.primary;

    const start = math.pi * .78;
    const sweep = math.pi * 1.44;
    canvas.drawArc(arcRect, start, sweep, false, trackPaint);
    canvas.drawArc(arcRect, start, sweep * progress, false, activePaint);

    final tickPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = colors.onSurfaceVariant.withValues(alpha: 0.55);
    for (var i = 0; i <= 6; i++) {
      final a = start + sweep * i / 6;
      final outer = center + Offset(math.cos(a), math.sin(a)) * 52;
      final inner = center + Offset(math.cos(a), math.sin(a)) * 47;
      canvas.drawLine(inner, outer, tickPaint);
    }

    final knobAngle = start + sweep * progress;
    final knobCenter =
        center + Offset(math.cos(knobAngle), math.sin(knobAngle)) * 42;
    canvas.drawCircle(
      knobCenter,
      5.5,
      Paint()..color = colors.primaryContainer,
    );
    canvas.drawCircle(
      knobCenter,
      3.2,
      Paint()..color = colors.onPrimaryContainer,
    );
  }

  @override
  bool shouldRepaint(covariant _SignalControlPainter oldDelegate) {
    return progress != oldDelegate.progress ||
        colors != oldDelegate.colors ||
        surfaces != oldDelegate.surfaces;
  }
}
