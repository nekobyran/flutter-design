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
    assert(destinations.isNotEmpty);
    assert(selectedIndex >= 0 && selectedIndex < destinations.length);

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final spec = AppMotionTokens.navigationIndicator;
    final radius = BorderRadius.circular(height / 2);

    return SafeArea(
      top: false,
      child: Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(
                  alpha: highContrast ? .22 : .13,
                ),
                blurRadius: 30,
                offset: const Offset(0, 12),
                spreadRadius: -8,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: blurSigma,
                sigmaY: blurSigma,
                tileMode: TileMode.mirror,
              ),
              child: SizedBox(
                key: const ValueKey('app-liquid-glass-bottom-bar'),
                height: height,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth =
                        constraints.maxWidth / destinations.length;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        _GlassBody(
                          scheme: scheme,
                          highContrast: highContrast,
                          radius: radius,
                        ),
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
                          child: _SelectedGlassLens(
                            blurSigma: blurSigma,
                            scheme: scheme,
                            highContrast: highContrast,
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
        ),
      ),
    );
  }
}

class _GlassBody extends StatelessWidget {
  const _GlassBody({
    required this.scheme,
    required this.highContrast,
    required this.radius,
  });

  final ColorScheme scheme;
  final bool highContrast;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GlassRimPainter(
        highlight: scheme.surfaceBright,
        shadow: scheme.shadow,
        radius: radius.topLeft.x,
        highContrast: highContrast,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.surfaceBright.withValues(alpha: highContrast ? .88 : .48),
              scheme.surface.withValues(alpha: highContrast ? .82 : .34),
              scheme.surfaceContainerHighest.withValues(
                alpha: highContrast ? .86 : .42,
              ),
            ],
            stops: const [0, .48, 1],
          ),
        ),
      ),
    );
  }
}

class _SelectedGlassLens extends StatelessWidget {
  const _SelectedGlassLens({
    required this.blurSigma,
    required this.scheme,
    required this.highContrast,
  });

  final double blurSigma;
  final ColorScheme scheme;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: highContrast ? .20 : .10),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: -3,
          ),
          BoxShadow(
            color: scheme.surfaceBright.withValues(alpha: .26),
            blurRadius: 10,
            offset: const Offset(0, -2),
            spreadRadius: -5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: blurSigma * .55,
            sigmaY: blurSigma * .55,
            tileMode: TileMode.mirror,
          ),
          child: CustomPaint(
            painter: _LensRimPainter(
              highlight: scheme.surfaceBright,
              shadow: scheme.shadow,
              highContrast: highContrast,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    scheme.surfaceBright.withValues(
                      alpha: highContrast ? .70 : .34,
                    ),
                    scheme.primary.withValues(alpha: highContrast ? .24 : .12),
                    scheme.surface.withValues(alpha: highContrast ? .66 : .28),
                  ],
                  stops: const [0, .45, 1],
                ),
              ),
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

class _GlassRimPainter extends CustomPainter {
  const _GlassRimPainter({
    required this.highlight,
    required this.shadow,
    required this.radius,
    required this.highContrast,
  });

  final Color highlight;
  final Color shadow;
  final double radius;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.75);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highContrast ? 1.5 : 1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          highlight.withValues(alpha: highContrast ? .86 : .62),
          highlight.withValues(alpha: .10),
          shadow.withValues(alpha: highContrast ? .34 : .18),
          highlight.withValues(alpha: .30),
        ],
        stops: const [0, .38, .72, 1],
      ).createShader(rect);
    canvas.drawRRect(rrect, rim);

    final innerRect = rect.deflate(1.25);
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .75
      ..color = highlight.withValues(alpha: highContrast ? .30 : .16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        innerRect,
        Radius.circular((radius - 1.25).clamp(0, radius)),
      ),
      inner,
    );
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter oldDelegate) {
    return highlight != oldDelegate.highlight ||
        shadow != oldDelegate.shadow ||
        radius != oldDelegate.radius ||
        highContrast != oldDelegate.highContrast;
  }
}

class _LensRimPainter extends CustomPainter {
  const _LensRimPainter({
    required this.highlight,
    required this.shadow,
    required this.highContrast,
  });

  final Color highlight;
  final Color shadow;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.75);
    final radius = Radius.circular(size.height / 2);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highContrast ? 1.6 : 1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          highlight.withValues(alpha: highContrast ? .92 : .76),
          highlight.withValues(alpha: .16),
          shadow.withValues(alpha: highContrast ? .30 : .14),
          highlight.withValues(alpha: .48),
        ],
        stops: const [0, .34, .70, 1],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, radius), rim);

    final topHighlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..color = highlight.withValues(alpha: highContrast ? .70 : .42);
    final y = 2.3;
    canvas.drawLine(
      Offset(size.height * .32, y),
      Offset(size.width - size.height * .32, y),
      topHighlight,
    );
  }

  @override
  bool shouldRepaint(covariant _LensRimPainter oldDelegate) {
    return highlight != oldDelegate.highlight ||
        shadow != oldDelegate.shadow ||
        highContrast != oldDelegate.highContrast;
  }
}
