import 'dart:math' as math;
import 'package:flutter/material.dart';

class AppAdaptiveMasterDetailLayout extends StatelessWidget {
  const AppAdaptiveMasterDetailLayout({
    super.key,
    required this.master,
    required this.detail,
    this.masterKey,
    this.detailKey,
    this.masterWidth,
    this.masterMinWidth = 300,
    this.masterMaxWidth = 520,
    this.onMasterWidthChanged,
    this.onMasterResizeEnd,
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
  final double? masterWidth;
  final double masterMinWidth;
  final double masterMaxWidth;
  final ValueChanged<double>? onMasterWidthChanged;
  final VoidCallback? onMasterResizeEnd;
  final double gap;
  final double detailRadius;
  final EdgeInsetsGeometry outerPadding;
  final Color? masterColor;
  final Color? detailColor;
  static const double expandedBreakpoint = 840,
      largeBreakpoint = 1200,
      expandedMasterWidth = 360,
      largeMasterWidth = 412;
  static double defaultMasterWidthFor(double windowWidth) =>
      windowWidth >= largeBreakpoint ? largeMasterWidth : expandedMasterWidth;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduce = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxAllowed = math.min(
          masterMaxWidth,
          math.max(masterMinWidth, constraints.maxWidth - 360),
        );
        final minAllowed = math.min(masterMinWidth, maxAllowed);
        final raw = masterWidth ?? defaultMasterWidthFor(constraints.maxWidth);
        final target = raw.clamp(minAllowed, maxAllowed).toDouble();
        final resize = onMasterWidthChanged != null;
        return Padding(
          padding: outerPadding,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(end: target),
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            builder: (context, width, _) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    key: masterKey,
                    color: masterColor ?? colors.surface,
                    child: SizedBox(width: width, child: master),
                  ),
                  if (resize)
                    _MasterDetailDragHandle(
                      onDelta: (delta) {
                        final proposed = raw + delta;
                        double elastic = proposed;
                        if (proposed < minAllowed) {
                          elastic = minAllowed + (proposed - minAllowed) * .38;
                        } else if (proposed > maxAllowed) {
                          elastic = maxAllowed + (proposed - maxAllowed) * .38;
                        }
                        onMasterWidthChanged!(elastic);
                      },
                      onEnd: onMasterResizeEnd,
                    )
                  else
                    SizedBox(width: gap),
                  Expanded(
                    key: detailKey,
                    child: Material(
                      color: detailColor ?? colors.surfaceContainerLow,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(detailRadius),
                        bottomLeft: Radius.circular(detailRadius),
                      ),
                      clipBehavior: detailRadius > 0
                          ? Clip.antiAlias
                          : Clip.none,
                      child: detail,
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _MasterDetailDragHandle extends StatelessWidget {
  const _MasterDetailDragHandle({required this.onDelta, this.onEnd});
  final ValueChanged<double> onDelta;
  final VoidCallback? onEnd;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragUpdate: (d) => onDelta(d.delta.dx),
        onHorizontalDragEnd: (_) => onEnd?.call(),
        child: SizedBox(
          key: const ValueKey('app-master-detail-drag-handle'),
          width: 13,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 2,
              height: 42,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
