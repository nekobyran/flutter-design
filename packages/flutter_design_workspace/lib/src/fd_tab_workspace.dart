import 'package:flutter/material.dart';

import 'fd_draggable_tab_strip.dart';
import 'fd_tab_controller.dart';
import 'fd_tab_tear_off.dart';
import 'fd_tab_transfer_coordinator.dart';
import 'fd_workspace_tab.dart';

class FdTabWorkspace extends StatelessWidget {
  const FdTabWorkspace({
    super.key,
    required this.controller,
    required this.transferCoordinator,
    required this.tearOffBackend,
    required this.detachedWindowBuilder,
    this.onCloseRequested,
    this.onClosed,
    this.emptyBuilder,
    this.tabStripHeight = 40,
  });

  final FdTabController controller;
  final FdTabTransferCoordinator transferCoordinator;
  final FdTabTearOffBackend tearOffBackend;
  final FdDetachedTabWindowBuilder detachedWindowBuilder;
  final FdTabCloseRequestedCallback? onCloseRequested;
  final FdTabClosedCallback? onClosed;
  final WidgetBuilder? emptyBuilder;
  final double tabStripHeight;

  Future<void> _tearOff(
    BuildContext context,
    FdWorkspaceTab tab,
    Offset globalPosition,
  ) async {
    await transferCoordinator.detach(
      parentContext: context,
      source: controller,
      tabId: tab.id,
      globalPosition: globalPosition,
      backend: tearOffBackend,
      windowBuilder: detachedWindowBuilder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final selected = controller.selectedTab;
        return Column(
          children: [
            FdDraggableTabStrip(
              controller: controller,
              height: tabStripHeight,
              onTearOff: (tab, position) => _tearOff(
                context,
                tab,
                position,
              ),
              onCloseRequested: onCloseRequested,
              onClosed: onClosed,
            ),
            Expanded(
              child: selected == null
                  ? (emptyBuilder?.call(context) ?? const SizedBox.shrink())
                  : KeyedSubtree(
                      key: ValueKey<String>(selected.id),
                      child: selected.builder(context, selected.session),
                    ),
            ),
          ],
        );
      },
    );
  }
}
