import 'package:flutter/material.dart';

Color _materialColor(Color opaque, Color acrylic, double visibility) {
  if (visibility == 0) return opaque;
  if (visibility == 1) return acrylic;
  // Fading to transparent changes coverage, not the Material hue. Interpolating
  // toward transparent black would darken the surface during the transition.
  final target = acrylic.a == 0 ? opaque.withValues(alpha: 0) : acrylic;
  return Color.lerp(opaque, target, visibility)!;
}

/// Publishes whether the native desktop material is live for a whole subtree.
///
/// The material itself is owned by the platform: the host runner arms a real
/// compositor material behind the window, and Flutter only decides *which
/// layers paint nothing* so that material stays visible. Every layer has to
/// agree on that one answer, so the answer is carried here instead of being
/// re-derived per widget.
///
/// Deriving it per widget is what produced the broken desktop-material states:
/// a layer that decided "transparent" from the theme's alpha tokens, while the
/// platform had not actually armed the material, exposed an unblurred hole --
/// a see-through sidebar and a page background that stopped short of the title
/// bar, because the window was showing the raw desktop rather than a material.
///
/// Wrap the window root once, then read it with [isVisible] or [layerFill].
class AppAcrylicMaterial extends InheritedNotifier<Animation<double>> {
  const AppAcrylicMaterial({
    super.key,
    required this.visible,
    Animation<double>? progress,
    required super.child,
  }) : super(notifier: progress);

  /// True while native material is confirmed live, including fade-out. The
  /// shared progress reaches zero before the controller releases the brush.
  final bool visible;

  double get visibility => visible ? notifier?.value ?? 1 : 0;

  /// Whether the layers directly above the material may paint nothing.
  ///
  /// Defaults to false, so a subtree that is mounted outside the scope stays
  /// opaque instead of showing whatever happens to be behind the window.
  static bool isVisible(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<AppAcrylicMaterial>()
            ?.visible ??
        false;
  }

  /// Resolves the fill for a layer that sits directly on the material.
  ///
  /// [opaque] is used whenever the material is not live, which keeps a single
  /// call site honest about both states instead of branching on alpha tokens.
  static Color layerFill(BuildContext context, Color opaque) {
    final material = context
        .dependOnInheritedWidgetOfExactType<AppAcrylicMaterial>();
    return _materialColor(
      opaque,
      Colors.transparent,
      material?.visibility ?? 0,
    );
  }

  /// Navigation keeps its own tier while revealing the root material.
  static Color navigationFill(BuildContext context, Color surface) {
    final material = context
        .dependOnInheritedWidgetOfExactType<AppAcrylicMaterial>();
    if (material == null) return surface;
    return Color.lerp(
      surface.withValues(alpha: 1),
      surface,
      material.visibility,
    )!;
  }

  /// The fill for the window-level background: the bottom-most Flutter layer,
  /// which must hand the whole window to the material when it is live and
  /// otherwise paint a normal surface that reaches every edge.
  static Color windowFill(BuildContext context, Color opaque) {
    return layerFill(context, opaque);
  }

  @override
  bool updateShouldNotify(AppAcrylicMaterial oldWidget) {
    return visible != oldWidget.visible || notifier != oldWidget.notifier;
  }
}

/// Reusable background surface that participates in [AppAcrylicMaterial].
///
/// Only the layers that sit directly on the window background may use this: the
/// window root, a main page underlay, and the navigation. Secondary and context
/// surfaces -- the context sidebar, a secondary detail pane, cards, dialogs,
/// menus, buttons, and text fields -- keep their normal opaque Material colors
/// so the desktop material never shows through a content page.
///
/// [opaqueColor] is used outside a live acrylic scope. [acrylicColor] defaults to
/// transparent, but navigation surfaces may provide a translucent Material tint.
class AppAcrylicSurface extends StatelessWidget {
  const AppAcrylicSurface({
    super.key,
    required this.opaqueColor,
    required this.child,
    this.acrylicColor = Colors.transparent,
  });

  final Color opaqueColor;
  final Color acrylicColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final material = context
        .dependOnInheritedWidgetOfExactType<AppAcrylicMaterial>();
    return ColoredBox(
      color: _materialColor(
        opaqueColor,
        acrylicColor,
        material?.visibility ?? 0,
      ),
      child: child,
    );
  }
}
