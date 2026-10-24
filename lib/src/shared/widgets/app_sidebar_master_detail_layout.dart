import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../theme/app_ui_tokens.dart';

import 'app_sidebar_layout.dart';
import 'app_vertical_split_ratio_handle.dart';

/// Persistent-context master/detail layout.
///
/// Wide layouts keep the context pane on the left and the primary workspace on
/// the right. The context pane can collapse with the same 0.5W/1.0W parallax
/// motion as [AppSidebarLayout]. Compact layouts keep the detail page primary
/// and reveal the context pane as an application-owned overlay.
class AppSidebarMasterDetailLayout extends StatelessWidget {
  const AppSidebarMasterDetailLayout({
    super.key,
    required this.sidebar,
    required this.detail,
    required this.compactSidebarOpen,
    required this.onCompactSidebarChanged,
    this.wideSidebarExpanded = true,
    this.sidebarKey,
    this.detailKey,
    this.breakpoint,
    this.sidebarWidth,
    this.sidebarMinWidth,
    this.sidebarMaxWidth,
    this.onSidebarWidthChanged,
    this.onSidebarResizeEnd,
    this.sidebarColor,
    this.detailColor,
    this.scrimColor,
    this.animationDuration = const Duration(milliseconds: 180),
  });

  final Widget sidebar;
  final Widget detail;
  final bool compactSidebarOpen;
  final ValueChanged<bool> onCompactSidebarChanged;

  /// Controls the expandable wide sidebar. This affects presentation only; the
  /// detail remains the primary page and its state is never replaced.
  final bool wideSidebarExpanded;
  final Key? sidebarKey;
  final Key? detailKey;
  final double? breakpoint;
  final double? sidebarWidth;
  final double? sidebarMinWidth;
  final double? sidebarMaxWidth;
  final ValueChanged<double>? onSidebarWidthChanged;
  final VoidCallback? onSidebarResizeEnd;
  final Color? sidebarColor;
  final Color? detailColor;
  final Color? scrimColor;
  final Duration animationDuration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final desktop = AppUiTokens.usesDesktopLayout(context);
    final defaultWidth = desktop
        ? AppUiTokens.desktopSidebarWidthFor(MediaQuery.sizeOf(context).width)
        : 288.0;
    final resolvedWidth = sidebarWidth ?? defaultWidth;
    final resolvedBreakpoint =
        breakpoint ?? (desktop ? AppUiTokens.desktopPaneBreakpoint : 840.0);
    // The context sidebar and detail are content surfaces, not navigation.
    // Both keep opaque Material roles so the desktop material only shows
    // through the window root, title bar and navigation. An explicit
    // [sidebarColor] or [detailColor] still overrides these defaults.
    final wideSidebarSurface = sidebarColor ?? scheme.surfaceContainerLow;
    final detailSurface = detailColor ?? scheme.surface;
    // Wide presentations round the detail's left edge on every platform.
    // Desktop keeps the 10dp pane profile, mobile keeps its 24dp profile.
    final wideDetailRadius = desktop ? AppUiTokens.desktopSurfaceRadius : 24.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= resolvedBreakpoint) {
          final reducedMotion = MediaQuery.disableAnimationsOf(context);
          final target = wideSidebarExpanded ? 1.0 : 0.0;
          return TweenAnimationBuilder<double>(
            key: const ValueKey('app-sidebar-master-detail-wide'),
            tween: Tween<double>(end: target),
            duration: reducedMotion
                ? Duration.zero
                : wideSidebarExpanded
                ? appSidebarOpenDuration
                : appSidebarCloseDuration,
            curve: wideSidebarExpanded
                ? Curves.easeOutCubic
                : Curves.easeInCubic,
            builder: (context, progress, _) {
              final adjustable = onSidebarWidthChanged != null;
              final minWidth =
                  sidebarMinWidth ??
                  (adjustable
                      ? constraints.maxWidth / 7
                      : desktop
                      ? AppUiTokens.desktopSidebarCompactWidth
                      : 216.0);
              final maxWidth =
                  sidebarMaxWidth ??
                  (adjustable
                      ? constraints.maxWidth * 6 / 7
                      : math.min(520.0, constraints.maxWidth - 360));
              final width = resolvedWidth.clamp(minWidth, maxWidth).toDouble();
              final resize = adjustable && progress >= .98;
              final sidebarOffset =
                  -width * appSidebarParallaxFactor * (1 - progress);
              return ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: width,
                      child: Transform.translate(
                        key: const ValueKey(
                          'app-sidebar-master-detail-wide-sidebar-motion',
                        ),
                        offset: Offset(sidebarOffset, 0),
                        child: IgnorePointer(
                          ignoring: progress < .98,
                          child: Material(
                            key: sidebarKey,
                            color: wideSidebarSurface,
                            child: sidebar,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: width * progress,
                      top: 0,
                      right: 0,
                      bottom: 0,
                      child: Material(
                        key: detailKey,
                        color: detailSurface,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(wideDetailRadius),
                          bottomLeft: Radius.circular(wideDetailRadius),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: detail,
                      ),
                    ),
                    if (resize)
                      Positioned(
                        left: width - appVerticalSplitRatioHandleHitWidth / 2,
                        top: 0,
                        bottom: 0,
                        width: appVerticalSplitRatioHandleHitWidth,
                        child: AppVerticalSplitRatioHandle(
                          ratio: width / constraints.maxWidth,
                          availableExtent: constraints.maxWidth,
                          minRatio: minWidth / constraints.maxWidth,
                          maxRatio: maxWidth / constraints.maxWidth,
                          resetRatio:
                              defaultWidth.clamp(minWidth, maxWidth) /
                              constraints.maxWidth,
                          semanticsLabel: '调整主列表与详情比例',
                          onRatioChanged: (ratio) => onSidebarWidthChanged!(
                            ratio * constraints.maxWidth,
                          ),
                          onChangeEnd: onSidebarResizeEnd,
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        }

        final resolvedSidebarWidth = resolvedWidth.clamp(
          desktop ? AppUiTokens.desktopSidebarCompactWidth : 216.0,
          constraints.maxWidth * 0.88,
        );
        final reducedMotion = MediaQuery.disableAnimationsOf(context);
        final duration = reducedMotion ? Duration.zero : animationDuration;
        return Stack(
          key: const ValueKey('app-sidebar-master-detail-compact'),
          fit: StackFit.expand,
          children: [
            Material(key: detailKey, color: detailSurface, child: detail),
            IgnorePointer(
              ignoring: !compactSidebarOpen,
              child: AnimatedOpacity(
                duration: duration,
                opacity: compactSidebarOpen ? 1 : 0,
                child: GestureDetector(
                  key: const ValueKey('app-sidebar-master-detail-scrim'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onCompactSidebarChanged(false),
                  child: ColoredBox(
                    color: scrimColor ?? scheme.scrim.withValues(alpha: 0.32),
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              key: const ValueKey('app-sidebar-master-detail-overlay'),
              duration: duration,
              curve: Curves.easeOutCubic,
              left: compactSidebarOpen ? 0 : -resolvedSidebarWidth,
              top: 0,
              bottom: 0,
              width: resolvedSidebarWidth,
              child: Material(
                key: sidebarKey,
                color: wideSidebarSurface,
                elevation: compactSidebarOpen ? 8 : 0,
                borderRadius: desktop
                    ? const BorderRadius.horizontal(
                        right: Radius.circular(
                          AppUiTokens.desktopSurfaceRadius,
                        ),
                      )
                    : null,
                clipBehavior: desktop ? Clip.antiAlias : Clip.none,
                child: sidebar,
              ),
            ),
          ],
        );
      },
    );
  }
}
