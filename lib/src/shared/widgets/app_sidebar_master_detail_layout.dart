import 'package:flutter/material.dart';

/// Persistent-context master/detail layout.
///
/// Wide layouts keep a context/list pane on the left and a rich detail/workspace
/// pane on the right. Compact layouts keep the detail page as the primary route
/// and reveal the context pane as an application-owned overlay. Both pane
/// surfaces fill the complete layout bounds; callers place SafeArea/inset
/// handling inside each pane so their backgrounds can extend behind system bars.
class AppSidebarMasterDetailLayout extends StatelessWidget {
  const AppSidebarMasterDetailLayout({
    super.key,
    required this.sidebar,
    required this.detail,
    required this.compactSidebarOpen,
    required this.onCompactSidebarChanged,
    this.sidebarKey,
    this.detailKey,
    this.breakpoint = 840,
    this.sidebarWidth = 320,
    this.sidebarColor,
    this.detailColor,
    this.scrimColor,
    this.animationDuration = const Duration(milliseconds: 180),
  });

  final Widget sidebar;
  final Widget detail;
  final bool compactSidebarOpen;
  final ValueChanged<bool> onCompactSidebarChanged;
  final Key? sidebarKey;
  final Key? detailKey;
  final double breakpoint;
  final double sidebarWidth;
  final Color? sidebarColor;
  final Color? detailColor;
  final Color? scrimColor;
  final Duration animationDuration;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            key: const ValueKey('app-sidebar-master-detail-wide'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                key: sidebarKey,
                width: sidebarWidth,
                child: Material(
                  color: sidebarColor ?? scheme.surfaceContainerLow,
                  child: sidebar,
                ),
              ),
              Expanded(
                key: detailKey,
                child: Material(
                  color: detailColor ?? scheme.surface,
                  child: detail,
                ),
              ),
            ],
          );
        }

        final resolvedSidebarWidth = sidebarWidth.clamp(
          240.0,
          constraints.maxWidth * 0.88,
        );
        final reducedMotion = MediaQuery.disableAnimationsOf(context);
        final duration = reducedMotion ? Duration.zero : animationDuration;
        return Stack(
          key: const ValueKey('app-sidebar-master-detail-compact'),
          fit: StackFit.expand,
          children: [
            Material(
              key: detailKey,
              color: detailColor ?? scheme.surface,
              child: detail,
            ),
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
                color: sidebarColor ?? scheme.surfaceContainerLow,
                elevation: compactSidebarOpen ? 8 : 0,
                child: sidebar,
              ),
            ),
          ],
        );
      },
    );
  }
}
