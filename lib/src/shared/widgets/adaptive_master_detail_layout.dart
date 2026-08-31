import 'package:flutter/material.dart';

class AppAdaptiveMasterDetailLayout extends StatelessWidget {
  const AppAdaptiveMasterDetailLayout({
    super.key,
    required this.master,
    required this.detail,
    this.masterKey,
    this.detailKey,
    this.masterWidth,
    this.gap = 16,
    this.detailRadius = 28,
    this.outerPadding = const EdgeInsets.symmetric(horizontal: 16),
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
                color: masterColor ?? colors.surface,

                child: SizedBox(width: resolvedMasterWidth, child: master),
              ),
              SizedBox(width: gap),
              Expanded(
                key: detailKey,
                child: Material(
                  color: detailColor ?? colors.surfaceContainerLow,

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
