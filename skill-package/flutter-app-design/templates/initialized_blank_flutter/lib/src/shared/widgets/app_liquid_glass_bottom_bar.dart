import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../../motion/app_motion.dart';
import 'adaptive_navigation_bar.dart';

/// One live page below a floating navigation bar. On Skia the upstream view
/// captures this page; on Impeller lenses read its live backdrop. The page is
/// mounted once, so scrolling, forms and selection keep their state.
class AppLiquidGlassPage extends StatelessWidget {
  const AppLiquidGlassPage({
    super.key,
    required this.body,
    required this.bottomNavigationBar,
  });

  final Widget body;
  final AppLiquidGlassBottomBar bottomNavigationBar;

  @override
  Widget build(BuildContext context) => LiquidGlassView(
    backgroundWidget: body,
    pixelRatio: 1,
    realTimeCapture: true,
    useSync: true,
    regionCapture: true,
    child: Align(alignment: Alignment.bottomCenter, child: bottomNavigationBar),
  );
}

/// Upstream shader glass restricted to the navigation surface. For Skia/Web,
/// place this in [AppLiquidGlassPage] so it can refract actual page content.
class AppLiquidGlassBottomBar extends StatelessWidget {
  const AppLiquidGlassBottomBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.height = 68,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 12),
    this.blurSigma = 3,
  });

  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double height;
  final EdgeInsetsGeometry margin;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    assert(destinations.isNotEmpty);
    assert(selectedIndex >= 0 && selectedIndex < destinations.length);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final spec = AppMotionTokens.navigationIndicator;
    return SafeArea(
      top: false,
      child: Padding(
        padding: margin,
        child: SizedBox(
          key: const ValueKey('app-liquid-glass-bottom-bar'),
          height: height,
          child: LiquidGlassLens(
            style: LiquidGlassStyle(
              shape: LiquidGlassShape.roundedRectangle(
                cornerRadius: height / 2,
              ),
              appearance: LiquidGlassAppearance(
                color: scheme.surface.withValues(
                  alpha: highContrast ? .8 : .18,
                ),
                blur: LiquidGlassBlur(sigmaX: blurSigma, sigmaY: blurSigma),
              ),
              refraction: const LiquidGlassRefraction(distortion: .08),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth / destinations.length;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedPositioned(
                      key: const ValueKey('app-liquid-glass-lens'),
                      duration: spec.durationFor(
                        reverse: false,
                        reduceMotion: reduceMotion,
                      ),
                      curve: spec.curve,
                      left: itemWidth * selectedIndex + 5,
                      top: 5,
                      bottom: 5,
                      width: itemWidth - 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer.withValues(
                            alpha: highContrast ? .95 : .6,
                          ),
                          borderRadius: BorderRadius.circular(height / 2),
                        ),
                      ),
                    ),
                    Material(
                      type: MaterialType.transparency,
                      child: Row(
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: i == selectedIndex,
                                label: destinations[i].label,
                                child: Tooltip(
                                  message: destinations[i].label,
                                  child: InkWell(
                                    key: ValueKey(
                                      'app-liquid-glass-destination-${destinations[i].label}',
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      height / 2,
                                    ),
                                    onTap: () => onDestinationSelected(i),
                                    child: _DestinationContent(
                                      destination: destinations[i],
                                      selected: i == selectedIndex,
                                      theme: theme,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _DestinationContent extends StatelessWidget {
  const _DestinationContent({
    required this.destination,
    required this.selected,
    required this.theme,
  });

  final AppDestination destination;
  final bool selected;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final scheme = theme.colorScheme;
    final color = selected ? scheme.onSurface : scheme.onSurfaceVariant;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          selected ? destination.selectedIcon : destination.icon,
          size: 22,
          color: color,
        ),
        const SizedBox(height: 2),
        Text(
          destination.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
