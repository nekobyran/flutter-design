import 'package:flutter/widgets.dart';

import 'fd_workspace_tab.dart';

typedef FdDetachedTabWindowBuilder = Widget Function(
  BuildContext context,
  FdWorkspaceTab tab,
);

abstract interface class FdTabTearOffBackend {
  Future<int?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required Offset globalPosition,
    required FdDetachedTabWindowBuilder windowBuilder,
  });

  Future<void> closeDetachedTab(int windowId);
}
