import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'adaptive_navigation_bar.dart';

/// One live page below a floating navigation bar. The page is mounted exactly
/// once, so scrolling, forms and selection keep their state.
class AppLiquidGlassPage extends StatelessWidget {
  const AppLiquidGlassPage({
    super.key,
    required this.body,
    required this.bottomNavigationBar,
  });

  final Widget body;
  final AppLiquidGlassBottomBar bottomNavigationBar;

  static Future<void>? _prewarmFuture;

  /// Optionally preload the upstream glass shaders before opening this page.
  /// Call after the app's first frame to keep startup rendering responsive.
  /// Repeated callers share the same upstream initialization.
  static Future<void> prewarm() =>
      _prewarmFuture ??= LiquidGlassWidgets.initialize();

  @override
  Widget build(BuildContext context) => GlassPage(
    background: body,
    enableBackgroundSampling: true,
    child: Align(alignment: Alignment.bottomCenter, child: bottomNavigationBar),
  );
}

/// Thin adapter over the upstream glass tab bar. Material, accessibility,
/// reduced motion and animation are owned by `liquid_glass_widgets`.
class AppLiquidGlassBottomBar extends StatelessWidget {
  const AppLiquidGlassBottomBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) => GlassTabBar.bottom(
    key: const ValueKey('app-liquid-glass-bottom-bar'),
    tabs: [
      for (final destination in destinations)
        GlassTab(
          icon: Icon(destination.icon),
          activeIcon: Icon(destination.selectedIcon),
          label: destination.label,
        ),
    ],
    selectedIndex: selectedIndex,
    onTabSelected: onDestinationSelected,
  );
}
