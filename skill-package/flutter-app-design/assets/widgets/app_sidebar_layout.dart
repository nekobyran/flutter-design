import 'package:flutter/material.dart';

const appSidebarOpenDuration = Duration(milliseconds: 192);
const appSidebarCloseDuration = Duration(milliseconds: 160);
const appSidebarParallaxFactor = 0.5;

/// Video-calibrated parallax sidebar layout.
///
/// The header is intentionally outside both motion layers so title/back anchors
/// remain geometrically stable. When the sidebar opens, the sidebar itself
/// travels only half of its own width while the page content travels one full
/// sidebar width. The content surface sits above the sidebar when closed, so the
/// half-offset sidebar remains fully occluded until the page starts moving.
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
    return (maxWidth * 0.30).clamp(240.0, 360.0).toDouble();
  }

  @override
  State<AppSidebarLayout> createState() => _AppSidebarLayoutState();
}

class _AppSidebarLayoutState extends State<AppSidebarLayout>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: appSidebarOpenDuration,
      reverseDuration: appSidebarCloseDuration,
      value: widget.expanded ? 1 : 0,
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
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
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.expanded ? 1 : 0;
    }
  }

  void _syncExpandedState() {
    if ((MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
      _controller.value = widget.expanded ? 1 : 0;
      return;
    }
    if (widget.expanded) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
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
                  animation: _progress,
                  builder: (context, _) {
                    final progress = _progress.value;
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
                              child: ColoredBox(
                                color:
                                    widget.sidebarColor ??
                                    scheme.surfaceContainerLow,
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
