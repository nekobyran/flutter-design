import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';

/// FlutterDesign's slider: a long pill track with the current value painted
/// inside a small thumb that stays within the track.
///
/// The control is built on the official [Slider]. Drag and tap handling,
/// keyboard shortcuts, focus traversal, RTL mapping and adjustable semantics
/// stay with Flutter; only the track, thumb, tick and overlay shapes and the
/// theme colors are app-owned.
class AppSlider extends StatelessWidget {
  const AppSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.semanticLabel,
    this.semanticFormatterCallback,
    this.valueFormatter,
    this.focusNode,
    this.autofocus = false,
  }) : assert(min <= max);

  /// The current value, clamped to [min] and [max] before it is shown.
  final double value;

  /// Called while the value changes. A null callback disables the control.
  final ValueChanged<double>? onChanged;

  /// Called when an interaction that changes the value starts.
  final ValueChanged<double>? onChangeStart;

  /// Called when an interaction that changes the value ends.
  final ValueChanged<double>? onChangeEnd;

  final double min;
  final double max;

  /// Node count for discrete sliders. Nodes are painted along the track.
  final int? divisions;

  /// Screen-reader label announced before the value.
  final String? semanticLabel;

  /// Formats the spoken value. Defaults to the visible value text.
  final String Function(double value)? semanticFormatterCallback;

  /// Formats the value painted in the thumb.
  ///
  /// Use this for units and media timestamps that do not fit the raw number.
  /// Long results are scaled down to stay inside the thumb.
  final String Function(double value)? valueFormatter;

  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onChanged != null;
    final clamped = value.clamp(min, max).toDouble();
    final formatter = valueFormatter ?? formatValue;
    final displayText = formatter(clamped);
    final thumbColor = enabled
        ? scheme.onPrimary
        : scheme.onSurface.withValues(alpha: 0.38);
    final thumbTextColor = enabled
        ? scheme.primary
        : (theme.brightness == Brightness.dark
              ? scheme.surface
              : scheme.onSurface);
    final fontSize = theme.textTheme.labelSmall?.fontSize ?? 11;
    final textScaler = MediaQuery.textScalerOf(context);
    final fitted = _fitLabel(
      text: displayText,
      textScaler: textScaler,
      baseFontSize: fontSize,
      textDirection: Directionality.of(context),
    );
    final thumbDiameter = math.max(24.0, math.min(56.0, fitted.width + 6));
    final trackHeight = math.max(32.0, thumbDiameter + 4);
    final hitDiameter = math.max(
      trackHeight,
      AppUiTokens.usesDesktopLayout(context) ? 32.0 : 48.0,
    );

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        // The Slider's own track height also drives its render height. On
        // mobile it reserves the touch target; the custom track shape still
        // paints the compact pill centered inside it.
        trackHeight: hitDiameter,
        padding: EdgeInsets.zero,
        trackShape: _AppSliderTrackShape(
          height: trackHeight,
          thumbRadius: thumbDiameter / 2,
          divisions: divisions,
          tickColor: scheme.onSurfaceVariant.withValues(
            alpha: enabled ? 0.62 : 0.38,
          ),
        ),
        thumbShape: _AppSliderThumbShape(
          diameter: thumbDiameter,
          color: thumbColor,
          textColor: thumbTextColor,
          text: displayText,
          fontSize: fitted.fontSize,
        ),
        tickMarkShape: const _AppSliderTickMarkShape(),
        overlayShape: _AppSliderOverlayShape(
          hitDiameter: hitDiameter,
          visualRadius: trackHeight / 2 - 1,
          color: scheme.onSurface.withValues(alpha: 0.18),
        ),
        showValueIndicator: ShowValueIndicator.never,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        disabledActiveTrackColor: scheme.onSurface.withValues(alpha: 0.12),
        disabledInactiveTrackColor: scheme.onSurface.withValues(alpha: 0.12),
        thumbColor: thumbColor,
        disabledThumbColor: thumbColor,
      ),
      child: SizedBox(
        height: hitDiameter,
        child: _withSemanticLabel(
          // The local overlay keeps the slider's value-indicator portal
          // reachable from its route root (flutter/flutter#190357).
          Overlay.wrap(
            alwaysSizeToContent: true,
            clipBehavior: Clip.none,
            child: Slider(
              value: clamped,
              min: min,
              max: max,
              divisions: divisions,
              semanticFormatterCallback:
                  semanticFormatterCallback ?? (next) => formatter(next),
              onChanged: onChanged,
              onChangeStart: onChangeStart,
              onChangeEnd: onChangeEnd,
              focusNode: focusNode,
              autofocus: autofocus,
            ),
          ),
        ),
      ),
    );
  }

  Widget _withSemanticLabel(Widget child) {
    final label = semanticLabel;
    if (label == null) {
      return child;
    }
    return Semantics(label: label, child: child);
  }

  /// Default visible and spoken value text: whole numbers stay whole, other
  /// values keep up to two decimals without trailing zeros.
  static String formatValue(double value) {
    if (!value.isFinite) {
      return value.toString();
    }
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.0001) {
      return rounded.toInt().toString();
    }
    final fixed = value.toStringAsFixed(2);
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

({double fontSize, double width}) _fitLabel({
  required String text,
  required TextScaler textScaler,
  required double baseFontSize,
  required TextDirection textDirection,
}) {
  var fontSize = math.min(textScaler.scale(baseFontSize), 20.0);
  var painter = _labelPainter(
    text,
    fontSize,
    const Color(0xFF000000),
    textDirection,
  );
  while (fontSize > 9 && painter.width > 38) {
    painter.dispose();
    fontSize -= 1;
    painter = _labelPainter(
      text,
      fontSize,
      const Color(0xFF000000),
      textDirection,
    );
  }
  final width = painter.width;
  painter.dispose();
  return (fontSize: fontSize, width: width);
}

TextPainter _labelPainter(
  String text,
  double fontSize,
  Color color,
  TextDirection textDirection,
) => TextPainter(
  text: TextSpan(
    text: text,
    style: TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1,
      letterSpacing: -0.2,
    ),
  ),
  textDirection: textDirection,
  textScaler: TextScaler.noScaling,
  maxLines: 1,
)..layout();

class _AppSliderTrackShape extends SliderTrackShape {
  const _AppSliderTrackShape({
    required this.height,
    required this.thumbRadius,
    required this.divisions,
    required this.tickColor,
  });

  final double height;
  final double thumbRadius;
  final int? divisions;
  final Color tickColor;

  @override
  // The thumb rect is already inset by [thumbRadius] plus a small gap, so the
  // slider must not apply the rounded-track padding a second time.
  bool get isRounded => false;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    // The thumb centre travels inside this rect, leaving room for the thumb
    // radius plus a small inset at both ends. The painted pill still spans the
    // full width in paint().
    final inset = thumbRadius + 2;
    return Rect.fromLTWH(
      offset.dx + inset,
      offset.dy,
      math.max(1.0, parentBox.size.width - inset * 2),
      height,
    ).translate(0, (parentBox.size.height - height) / 2);
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final pillRect = Rect.fromLTWH(
      offset.dx,
      trackRect.top,
      parentBox.size.width,
      trackRect.height,
    );
    final radius = Radius.circular(trackRect.height / 2);
    final pill = RRect.fromRectAndRadius(pillRect, radius);
    final inactiveColor = ColorTween(
      begin: sliderTheme.disabledInactiveTrackColor,
      end: sliderTheme.inactiveTrackColor,
    ).evaluate(enableAnimation)!;
    final activeColor = ColorTween(
      begin: sliderTheme.disabledActiveTrackColor,
      end: sliderTheme.activeTrackColor,
    ).evaluate(enableAnimation)!;
    final canvas = context.canvas;

    canvas.drawRRect(pill, Paint()..color = inactiveColor);
    final activeEdge = thumbCenter.dx;
    final activeRect = textDirection == TextDirection.rtl
        ? Rect.fromLTRB(
            activeEdge,
            trackRect.top,
            pillRect.right,
            trackRect.bottom,
          )
        : Rect.fromLTRB(
            pillRect.left,
            trackRect.top,
            activeEdge,
            trackRect.bottom,
          );
    if (activeRect.width > 0) {
      canvas
        ..save()
        ..clipRRect(pill)
        ..drawRect(activeRect, Paint()..color = activeColor)
        ..restore();
    }
    final tickCount = divisions ?? 0;
    if (tickCount > 1) {
      final tickPaint = Paint()..color = tickColor;
      for (var index = 1; index < tickCount; index++) {
        canvas.drawCircle(
          Offset(
            trackRect.left + trackRect.width * index / tickCount,
            trackRect.center.dy,
          ),
          2,
          tickPaint,
        );
      }
    }
  }
}

/// Reserves the full touch target while painting focus feedback only inside
/// the visible pill.
class _AppSliderOverlayShape extends SliderComponentShape {
  const _AppSliderOverlayShape({
    required this.hitDiameter,
    required this.visualRadius,
    required this.color,
  });

  final double hitDiameter;
  final double visualRadius;
  final Color color;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.square(hitDiameter);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas.drawCircle(
      center,
      Tween<double>(begin: 0, end: visualRadius).evaluate(activationAnimation),
      Paint()..color = color,
    );
  }
}

class _AppSliderThumbShape extends SliderComponentShape {
  const _AppSliderThumbShape({
    required this.diameter,
    required this.color,
    required this.textColor,
    required this.text,
    required this.fontSize,
  });

  final double diameter;
  final Color color;
  final Color textColor;
  final String text;
  final double fontSize;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.square(diameter);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final radius = diameter / 2;
    canvas.drawCircle(center, radius, Paint()..color = color);

    final painter = _labelPainter(text, fontSize, textColor, textDirection);
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }
}

class _AppSliderTickMarkShape extends SliderTickMarkShape {
  const _AppSliderTickMarkShape();

  @override
  Size getPreferredSize({
    required SliderThemeData sliderTheme,
    required bool isEnabled,
  }) => Size.zero;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    required bool isEnabled,
    required TextDirection textDirection,
  }) {
    // Nodes are painted by _AppSliderTrackShape so their positions follow the
    // inset thumb rect exactly.
  }
}
