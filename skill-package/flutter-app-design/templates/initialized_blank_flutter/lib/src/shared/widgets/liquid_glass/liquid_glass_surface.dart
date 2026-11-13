import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_design_glass/flutter_design_glass.dart';

/// Loads the self-authored glass fragment shader once for the whole app.
///
/// The shader ships in the `flutter_design_glass` package and is loaded through
/// that package's public loader. When the asset is unavailable the surface
/// falls back to a painted translucent material.
class LiquidGlassShader {
  LiquidGlassShader._();

  static ui.FragmentProgram? _program;
  static Future<void>? _loading;

  static ui.FragmentProgram? get program => _program;

  /// Compiles the native shader ahead of the first glass frame. Repeated calls
  /// share one future.
  static Future<void> prewarm() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      _program = await loadLiquidGlassProgram();
    } catch (_) {
      // Keep the painted fallback when the optional package is not resolved.
    }
  }
}

/// Blur-and-tint material used before the shader is ready, without a sampling
/// host, or on backends that cannot read back a layer.
class LiquidGlassFallback extends StatelessWidget {
  const LiquidGlassFallback({
    super.key,
    required this.radius,
    required this.topColor,
    required this.bottomColor,
  });

  final double radius;
  final Color topColor;
  final Color bottomColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [topColor, bottomColor],
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the captured page through the runtime shader. The shader bends the
/// sample near the capsule rim, magnifies content under the selection lens and
/// adds a thin specular response.
class LiquidGlassShaderPainter extends CustomPainter {
  LiquidGlassShaderPainter({
    required this.shader,
    required this.texture,
    required this.sampleOrigin,
    required this.sampleScale,
    required this.cornerRadius,
    required this.lensCenter,
    required this.lensRadius,
    required this.tint,
    required this.accent,
    required this.specular,
  });

  final ui.FragmentShader shader;
  final ui.Image texture;
  final Offset sampleOrigin;
  final Size sampleScale;
  final double cornerRadius;
  final Offset lensCenter;
  final double lensRadius;
  final Color tint;
  final Color accent;
  final double specular;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Named slots keep the Dart bindings tied to the shader's declarations.
    shader
      ..getUniformFloat('uWidth').set(size.width)
      ..getUniformFloat('uHeight').set(size.height)
      ..getUniformFloat('uOriginX').set(sampleOrigin.dx)
      ..getUniformFloat('uOriginY').set(sampleOrigin.dy)
      ..getUniformFloat('uScaleX').set(sampleScale.width)
      ..getUniformFloat('uScaleY').set(sampleScale.height)
      ..getUniformFloat('uLensX').set(lensCenter.dx)
      ..getUniformFloat('uLensY').set(lensCenter.dy)
      ..getUniformFloat('uLensRadius').set(lensRadius)
      ..getUniformFloat('uLensMagnify').set(0.9)
      ..getUniformFloat('uCornerRadius').set(cornerRadius)
      ..getUniformFloat('uRefraction').set(6.5)
      ..getUniformFloat('uEdgeWidth').set(14)
      ..getUniformFloat('uTintR').set(tint.r)
      ..getUniformFloat('uTintG').set(tint.g)
      ..getUniformFloat('uTintB').set(tint.b)
      ..getUniformFloat('uTintA').set(tint.a)
      ..getUniformFloat('uAccentR').set(accent.r)
      ..getUniformFloat('uAccentG').set(accent.g)
      ..getUniformFloat('uAccentB').set(accent.b)
      ..getUniformFloat('uIntensity').set(1)
      ..getUniformFloat('uChromatic').set(0.7)
      ..getUniformFloat('uSpecular').set(specular);
    final sampler = shader.getImageSampler('uTexture');
    shader.setImageSampler(
      sampler.shaderIndex,
      texture,
      filterQuality: ui.FilterQuality.low,
    );
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(LiquidGlassShaderPainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.texture != texture ||
        oldDelegate.sampleOrigin != sampleOrigin ||
        oldDelegate.sampleScale != sampleScale ||
        oldDelegate.cornerRadius != cornerRadius ||
        oldDelegate.lensCenter != lensCenter ||
        oldDelegate.lensRadius != lensRadius ||
        oldDelegate.tint != tint ||
        oldDelegate.accent != accent ||
        oldDelegate.specular != specular;
  }
}
