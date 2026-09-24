import 'dart:async';

import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';

const appSidebarOpenDuration = AppMotionTokens.navigationSidebarOpenDuration;
const appSidebarCloseDuration = AppMotionTokens.navigationSidebarCloseDuration;
const appSidebarParallaxFactor = 0.5;
const appSidebarViewportFraction = 0.28;
const appSidebarMinWidth = 248.0;
const appSidebarMaxWidth = 428.0;

/// Video-calibrated parallax left-sidebar layout.
///
/// The uploaded desktop recording shows a left panel that reveals from the left
/// edge while the page content slides right. The sidebar visual surface is
/// custom-painted so its selected rows and right edge sit on one continuous
/// layer instead of looking like a generic Drawer/Card.
class AppSidebarLayout extends StatefulWidget {
  const AppSidebarLayout({
    super.key,
    required this.expanded,
    required this.header,
    required this.sidebar,
    required this.child,
    this.headerHeight = 64,
    this.sidebarWidth,
    this.contentColor,
    this.sidebarColor,
  });

  final bool expanded;
  final Widget header;
  final Widget sidebar;
  final Widget child;
  final double headerHeight;
  final double? sidebarWidth;
  final Color? contentColor;
  final Color? sidebarColor;

  static double resolveSidebarWidth(double maxWidth) {
    return (maxWidth * appSidebarViewportFraction)
        .clamp(appSidebarMinWidth, appSidebarMaxWidth)
        .toDouble();
  }

  @override
  State<AppSidebarLayout> createState() => _AppSidebarLayoutState();
}

class _AppSidebarLayoutState extends State<AppSidebarLayout>
    with SingleTickerProviderStateMixin {
  late final AppMotionController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AppMotionController(
      vsync: this,
      spec: AppMotionTokens.navigationSidebar,
      initialValue: widget.expanded ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(covariant AppSidebarLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded == widget.expanded) return;
    _syncExpandedState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion.reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_motion.reduceMotion) {
      _motion.jumpTo(widget.expanded ? 1 : 0);
    }
  }

  void _syncExpandedState() {
    unawaited(_motion.animateTo(widget.expanded ? 1 : 0));
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        SizedBox(
          key: const ValueKey('app-sidebar-stable-header'),
          height: widget.headerHeight,
          width: double.infinity,
          child: ColoredBox(
            color: widget.contentColor ?? scheme.surface,
            child: widget.header,
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width =
                  widget.sidebarWidth ??
                  AppSidebarLayout.resolveSidebarWidth(constraints.maxWidth);
              return ClipRect(
                child: AnimatedBuilder(
                  animation: _motion,
                  builder: (context, _) {
                    final progress = _motion.value.clamp(0.0, 1.0);
                    final sidebarOffset =
                        -width * appSidebarParallaxFactor * (1 - progress);
                    final contentOffset = width * progress;
                    return Stack(
                      clipBehavior: Clip.hardEdge,
                      fit: StackFit.expand,
                      children: [
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: width,
                          child: Transform.translate(
                            key: const ValueKey('app-sidebar-motion-layer'),
                            offset: Offset(sidebarOffset, 0),
                            child: IgnorePointer(
                              ignoring: progress < 0.98,
                              child: AppSidebarSurface(
                                color:
                                    widget.sidebarColor ??
                                    scheme.surfaceContainerLow,
                                edgeColor: scheme.outlineVariant.withValues(
                                  alpha: 0.40,
                                ),
                                child: widget.sidebar,
                              ),
                            ),
                          ),
                        ),
                        Positioned.fill(
                          child: Transform.translate(
                            key: const ValueKey(
                              'app-sidebar-content-motion-layer',
                            ),
                            offset: Offset(contentOffset, 0),
                            child: ColoredBox(
                              color: widget.contentColor ?? scheme.surface,
                              child: widget.child,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class AppSidebarSurface extends StatelessWidget {
  const AppSidebarSurface({
    super.key,
    required this.color,
    required this.edgeColor,
    required this.child,
  });

  final Color color;
  final Color edgeColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        key: const ValueKey('app-left-sidebar-custom-paint'),
        painter: AppSidebarSurfacePainter(color: color, edgeColor: edgeColor),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

class AppSidebarSurfacePainter extends CustomPainter {
  const AppSidebarSurfacePainter({
    required this.color,
    required this.edgeColor,
  });

  final Color color;
  final Color edgeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = color);

    final edgeRect = Rect.fromLTWH(size.width - 1, 0, 1, size.height);
    canvas.drawRect(edgeRect, Paint()..color = edgeColor);

    final fadeRect = Rect.fromLTWH(size.width - 18, 0, 18, size.height);
    canvas.drawRect(
      fadeRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.transparent,
            edgeColor.withValues(alpha: edgeColor.a * 0.35),
          ],
        ).createShader(fadeRect),
    );
  }

  @override
  bool shouldRepaint(covariant AppSidebarSurfacePainter oldDelegate) {
    return color != oldDelegate.color || edgeColor != oldDelegate.edgeColor;
  }
}
