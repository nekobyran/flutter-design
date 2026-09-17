import 'package:flutter/widgets.dart';
import 'package:multiview_desktop/multiview_desktop.dart';

import '../fd_tab_tear_off.dart';
import '../fd_workspace_tab.dart';

class FdMultiViewTabBackend implements FdTabTearOffBackend {
  const FdMultiViewTabBackend({
    this.initialSize = const Size(960, 720),
    this.minimumSize = const Size(420, 320),
    this.titleBarStyle = TitleBarStyle.hidden,
    this.tearOffAnchor = const Offset(120, 20),
  });

  final Size initialSize;
  final Size minimumSize;
  final TitleBarStyle titleBarStyle;

  /// Pointer offset inside the newly detached window.
  final Offset tearOffAnchor;

  @override
  Future<int?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required Offset globalPosition,
    required FdDetachedTabWindowBuilder windowBuilder,
  }) async {
    final sourceWindow = MultiViewDesktop.of(parentContext);
    Offset? sourcePosition;
    try {
      sourcePosition = await sourceWindow.getPosition();
    } catch (_) {
      // Positioning is best-effort. Window creation must not fail only because
      // one compositor cannot report the source frame position.
    }

    final publicId = await openWindow(
      (context, id) => windowBuilder(context, tab),
      parentContext: parentContext,
      options: WindowOptions(
        title: tab.title,
        size: initialSize,
        minimumSize: minimumSize,
        alignment: Alignment.topCenter,
        titleBarStyle: titleBarStyle,
      ),
    );

    if (sourcePosition != null) {
      try {
        final detached = MultiViewDesktop.fromId(publicId);
        await detached.setPosition(
          sourcePosition + globalPosition - tearOffAnchor,
        );
      } catch (_) {
        // Keep the successfully-created window if explicit positioning is not
        // supported by the current desktop compositor/backend.
      }
    }
    return publicId;
  }
}
