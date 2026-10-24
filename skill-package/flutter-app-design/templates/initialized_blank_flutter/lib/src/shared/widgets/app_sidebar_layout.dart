import 'dart:async';

import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';
import '../../theme/app_ui_tokens.dart';
import 'app_acrylic_material.dart';

const appSidebarOpenDuration = AppMotionTokens.navigationSidebarOpenDuration;
const appSidebarCloseDuration = AppMotionTokens.navigationSidebarCloseDuration;
const appSidebarParallaxFactor = 0.5;

/// Sidebar width as a share of the window, clamped to the desktop band.
///
/// The band was 248..428 while the shell navigation rail still used a 48 dp
/// row rhythm; both were trimmed together so every desktop sidebar in the app
/// reads at the same density instead of the demo panes looking oversized next
/// to the 224 wide shell sidebar.
const appSidebarViewportFraction = 0.26;
const appSidebarMinWidth = 220.0;
const appSidebarMaxWidth = 384.0;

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
    this.headerHeight,
    this.sidebarWidth,
    this.contentColor,
    this.sidebarColor,
  });

  final bool expanded;
  final Widget header;
  final Widget sidebar;
  final Widget child;
  final double? headerHeight;
  final double? sidebarWidth;
  final Color? contentColor;
  final Color? sidebarColor;

  static double resolveSidebarWidth(double maxWidth, {bool desktop = false}) {
    if (desktop) return AppUiTokens.desktopSidebarWidthFor(maxWidth);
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // The primary page and its header follow the window material. The context
    // sidebar retains an opaque surface; explicit color overrides are honored.
    final contentSurface =
        widget.contentColor ??
        AppAcrylicMaterial.windowFill(context, scheme.surface);
    final sidebarSurface = widget.sidebarColor ?? scheme.surfaceContainerLow;
    return Column(
      children: [
        ConstrainedBox(
          key: const ValueKey('app-sidebar-stable-header'),
          constraints: BoxConstraints(
            minHeight:
                widget.headerHeight ??
                (AppUiTokens.usesDesktopLayout(context)
                    ? AppUiTokens.desktopPaneHeaderHeight
                    : 64),
            minWidth: double.infinity,
          ),
          child: ColoredBox(color: contentSurface, child: widget.header),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width =
                  widget.sidebarWidth ??
                  AppSidebarLayout.resolveSidebarWidth(
                    AppUiTokens.usesDesktopLayout(context)
                        ? MediaQuery.sizeOf(context).width
                        : constraints.maxWidth,
                    desktop: AppUiTokens.usesDesktopLayout(context),
                  );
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
                                color: sidebarSurface,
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
                              color: contentSurface,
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
    required this.child,
  });

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        key: const ValueKey('app-left-sidebar-custom-paint'),
        painter: AppSidebarSurfacePainter(color: color),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

class AppSidebarSurfacePainter extends CustomPainter {
  const AppSidebarSurfacePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant AppSidebarSurfacePainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
