import 'dart:ui' as ui;

/// Asset key shared by the widget and any host that consumes this package.
const String liquidGlassShaderAsset =
    'packages/flutter_design_glass/shaders/flutter_design_glass.frag';

/// Compiles the glass shader for hosts that want to prewarm it directly.
Future<ui.FragmentProgram> loadLiquidGlassProgram() {
  return ui.FragmentProgram.fromAsset(liquidGlassShaderAsset);
}
