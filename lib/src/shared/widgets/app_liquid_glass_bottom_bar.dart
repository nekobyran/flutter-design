import 'dart:ui';
import 'package:flutter/material.dart';
import '../../motion/app_motion.dart';
import 'adaptive_navigation_bar.dart';

class AppLiquidGlassBottomBar extends StatelessWidget {
  const AppLiquidGlassBottomBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.height = 68,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 12),
    this.blurSigma = 18,
  });
  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final double height;
  final EdgeInsetsGeometry margin;
  final double blurSigma;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final spec = AppMotionTokens.navigationIndicator;
    return SafeArea(
      top: false,
      child: Padding(
        padding: margin,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: Material(
              key: const ValueKey('app-liquid-glass-bottom-bar'),
              color: scheme.surface.withValues(alpha: .58),
              child: SizedBox(
                height: height,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final itemWidth = c.maxWidth / destinations.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          key: const ValueKey('app-liquid-glass-bubble'),
                          duration: spec.durationFor(
                            reverse: false,
                            reduceMotion: reduce,
                          ),
                          curve: spec.curve,
                          left: itemWidth * selectedIndex + 6,
                          top: 6,
                          bottom: 6,
                          width: itemWidth - 12,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: scheme.primaryContainer.withValues(
                                alpha: .72,
                              ),
                              border: Border.all(
                                color: scheme.onSurface.withValues(alpha: .08),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: scheme.primary.withValues(alpha: .18),
                                  blurRadius: 22,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < destinations.length; i++)
                              Expanded(
                                child: Tooltip(
                                  message: destinations[i].label,
                                  child: InkWell(
                                    key: ValueKey(
                                      'app-liquid-glass-destination-${destinations[i].label}',
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () => onDestinationSelected(i),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          i == selectedIndex
                                              ? destinations[i].selectedIcon
                                              : destinations[i].icon,
                                          size: 22,
                                          color: i == selectedIndex
                                              ? scheme.onPrimaryContainer
                                              : scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          destinations[i].label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: i == selectedIndex
                                                    ? scheme.onPrimaryContainer
                                                    : scheme.onSurfaceVariant,
                                                fontWeight: i == selectedIndex
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
