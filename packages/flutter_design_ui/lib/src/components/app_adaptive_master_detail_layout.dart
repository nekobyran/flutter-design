import 'package:flutter/material.dart';

import '../theme/fd_surface_theme.dart';

class AppAdaptiveMasterDetailLayout extends StatelessWidget {
  const AppAdaptiveMasterDetailLayout({
    super.key,
    required this.master,
    required this.detail,
    this.masterKey,
    this.detailKey,
    this.masterWidth,
    this.gap = 0,
    this.detailRadius = 0,
    this.outerPadding = EdgeInsets.zero,

    this.masterColor,
    this.detailColor,
  });

  final Widget master;
  final Widget detail;
  final Key? masterKey;
  final Key? detailKey;

  /// Overrides the Animeko-referenced adaptive width when non-null.
  final double? masterWidth;
  final double gap;
  final double detailRadius;
  final EdgeInsetsGeometry outerPadding;
  final Color? masterColor;
  final Color? detailColor;

  static const double expandedBreakpoint = 840;
  static const double largeBreakpoint = 1200;
  static const double expandedMasterWidth = 360;
  static const double largeMasterWidth = 412;

  static double defaultMasterWidthFor(double windowWidth) =>
      windowWidth >= largeBreakpoint ? largeMasterWidth : expandedMasterWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final surfaces = FdSurfaceTheme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final resolvedMasterWidth =
            masterWidth ?? defaultMasterWidthFor(constraints.maxWidth);
        return Padding(
          padding: outerPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                key: masterKey,
                color: masterColor ?? surfaces.containerLow,

                child: SizedBox(width: resolvedMasterWidth, child: master),
              ),
              SizedBox(width: gap),
              Expanded(
                key: detailKey,
                child: Material(
                  color: detailColor ?? surfaces.surface,

                  borderRadius: BorderRadius.circular(detailRadius),
                  clipBehavior: Clip.antiAlias,
                  child: detail,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
