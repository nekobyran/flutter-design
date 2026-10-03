import 'package:flutter/material.dart';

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
class AppAcrylicMaterial extends InheritedWidget {
  const AppAcrylicMaterial({
    super.key,
    required this.visible,
    required super.child,
  });

  /// True only when the platform confirmed a live material *and* the user asked
  /// for it. Either half missing means the layers keep their opaque fills.
  final bool visible;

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
    return isVisible(context) ? Colors.transparent : opaque;
  }

  /// The fill for the window-level background: the bottom-most Flutter layer,
  /// which must hand the whole window to the material when it is live and
  /// otherwise paint a normal surface that reaches every edge.
  static Color windowFill(BuildContext context, Color opaque) {
    return layerFill(context, opaque);
  }

  @override
  bool updateShouldNotify(AppAcrylicMaterial oldWidget) {
    return visible != oldWidget.visible;
  }
}

/// Reusable background surface that participates in [AppAcrylicMaterial].
///
/// Use this for window, page, navigation, or pane backgrounds that should reveal
/// the native desktop material when it is live. Content surfaces such as cards,
/// dialogs, menus, and text fields should keep their normal opaque Material
/// colors instead.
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
    return ColoredBox(
      color: AppAcrylicMaterial.isVisible(context) ? acrylicColor : opaqueColor,
      child: child,
    );
  }
}
