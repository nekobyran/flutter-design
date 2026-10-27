import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_ui_tokens.dart';

import 'app_acrylic_material.dart';
import 'app_vertical_split_ratio_handle.dart';

class AppAdaptiveMasterDetailLayout extends StatelessWidget {
  const AppAdaptiveMasterDetailLayout({
    super.key,
    required this.master,
    required this.detail,
    this.masterKey,
    this.detailKey,
    this.masterWidth,
    this.masterMinWidth,
    this.masterMaxWidth,
    this.onMasterWidthChanged,
    this.onMasterResizeEnd,
    this.gap = 0,
    this.detailRadius,
    this.roundedDetail = true,
    this.outerPadding = EdgeInsets.zero,
    this.masterColor,
    this.detailColor,
  });

  final Widget master;
  final Widget detail;
  final Key? masterKey;
  final Key? detailKey;
  final double? masterWidth;
  final double? masterMinWidth;
  final double? masterMaxWidth;
  final ValueChanged<double>? onMasterWidthChanged;
  final VoidCallback? onMasterResizeEnd;
  final double gap;
  final double? detailRadius;

  /// Whether the side-by-side detail pane carries the shared content-pane
  /// corners on its top-left and bottom-left edges. Every wide presentation
  /// uses them, including desktop and landscape mobile, so the default is on.
  /// Desktop keeps the 10dp desktop pane profile and mobile keeps its 24dp
  /// pane profile; [detailRadius] still overrides the exact geometry.
  final bool roundedDetail;
  final EdgeInsetsGeometry outerPadding;
  final Color? masterColor;
  final Color? detailColor;

  static const double expandedBreakpoint = 840,
      largeBreakpoint = 1200,
      expandedMasterWidth = 360,
      largeMasterWidth = 412;

  static double defaultMasterWidthFor(
    double windowWidth, {
    bool desktop = false,
  }) => desktop
      ? AppUiTokens.desktopSidebarWidthFor(windowWidth)
      : windowWidth >= largeBreakpoint
      ? largeMasterWidth
      : expandedMasterWidth;

  static double breakpointFor(BuildContext context) =>
      AppUiTokens.usesDesktopLayout(context)
      ? AppUiTokens.desktopPaneBreakpoint
      : expandedBreakpoint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final desktop = AppUiTokens.usesDesktopLayout(context);
    final radius =
        detailRadius ??
        (desktop
            ? AppUiTokens.desktopSurfaceRadius
            : roundedDetail
            ? 24.0
            : 0.0);
    final defaultWidth = defaultMasterWidthFor(
      MediaQuery.sizeOf(context).width,
      desktop: desktop,
    );
    final masterSurface =
        masterColor ?? AppAcrylicMaterial.layerFill(context, colors.surface);
    // The secondary detail pane is a content surface, not the window root or
    // the navigation. It keeps its opaque semantic role so the desktop
    // material never shows through a side/detail page; only an explicit
    // [detailColor] overrides it. The primary master pane keeps its existing
    // root/navigation semantics.
    final detailSurface = detailColor ?? colors.surfaceContainerLow;
    final reduce = MediaQuery.disableAnimationsOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = outerPadding.resolve(Directionality.of(context));
        final contentWidth = math.max(
          0.0,
          constraints.maxWidth - padding.horizontal,
        );
        final resize = onMasterWidthChanged != null;
        final handleWidth = resize ? appVerticalSplitRatioHandleHitWidth : gap;
        final resizableExtent = math.max(1.0, contentWidth - handleWidth);
        final minAllowed =
            masterMinWidth ??
            (resize
                ? resizableExtent / 7
                : desktop
                ? AppUiTokens.desktopSidebarCompactWidth
                : 300.0);
        final maxAllowed =
            masterMaxWidth ??
            (resize
                ? resizableExtent * 6 / 7
                : math.min(520.0, math.max(minAllowed, resizableExtent - 360)));
        final raw = masterWidth ?? defaultWidth;
        final target = raw.clamp(minAllowed, maxAllowed).toDouble();

        Widget buildRow(double width) {
          final masterPane = Material(
            key: masterKey,
            color: masterSurface,

            child: SizedBox(width: width, child: master),
          );
          final detailPane = Expanded(
            child: Material(
              key: detailKey,
              color: detailSurface,

              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(radius),
                bottomLeft: Radius.circular(radius),
              ),
              clipBehavior: radius > 0 ? Clip.antiAlias : Clip.none,
              child: detail,
            ),
          );
          if (!resize) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                masterPane,
                SizedBox(width: gap),
                detailPane,
              ],
            );
          }
          // The handle is an overlay in the resize layout: its overscroll
          // translation has to stay visible above the opaque detail surface
          // when the ratio is pushed past 6:1. The Row keeps the same master,
          // handle slot and detail geometry as before.
          return Stack(
            fit: StackFit.expand,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  masterPane,
                  const SizedBox(width: appVerticalSplitRatioHandleHitWidth),
                  detailPane,
                ],
              ),
              PositionedDirectional(
                start: width,
                top: 0,
                bottom: 0,
                width: appVerticalSplitRatioHandleHitWidth,
                child: AppVerticalSplitRatioHandle(
                  ratio: (target / resizableExtent).clamp(0.0, 1.0).toDouble(),
                  minRatio: (minAllowed / resizableExtent)
                      .clamp(0.0, 1.0)
                      .toDouble(),
                  maxRatio: (maxAllowed / resizableExtent)
                      .clamp(0.0, 1.0)
                      .toDouble(),
                  resetRatio: (defaultWidth / resizableExtent)
                      .clamp(
                        minAllowed / resizableExtent,
                        maxAllowed / resizableExtent,
                      )
                      .toDouble(),
                  availableExtent: resizableExtent,
                  onRatioChanged: (ratio) =>
                      onMasterWidthChanged!(ratio * resizableExtent),
                  onChangeEnd: onMasterResizeEnd,
                ),
              ),
            ],
          );
        }

        return Padding(
          padding: outerPadding,
          child: resize
              // Direct manipulation follows the pointer exactly; only
              // programmatic/default width changes use implicit motion.
              ? buildRow(target)
              : TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: target),
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  builder: (context, width, _) => buildRow(width),
                ),
        );
      },
    );
  }
}

/// Keeps narrow resizable panes usable without limiting their split ratio.
/// Content wider than the pane can be scrolled horizontally; vertical scrolling
/// remains owned by the child, and its state stays mounted during resizing.
class AppMasterDetailContentViewport extends StatelessWidget {
  const AppMasterDetailContentViewport({
    super.key,
    required this.child,
    required this.minContentWidth,
  });

  final Widget child;
  final double minContentWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: math.max(minContentWidth, constraints.maxWidth),
        height: constraints.maxHeight,
        child: child,
      ),
    ),
  );
}
