import 'package:flutter/widgets.dart';
import 'package:multiview_desktop/multiview_desktop.dart';

import '../fd_tab_tear_off.dart';
import '../fd_workspace_tab.dart';

class FdMultiViewTabBackend implements FdTabTearOffBackend {
  const FdMultiViewTabBackend({
    this.initialSize = const Size(960, 720),
    this.minimumSize = const Size(420, 320),
    this.titleBarStyle = TitleBarStyle.hidden,
  });

  final Size initialSize;
  final Size minimumSize;
  final TitleBarStyle titleBarStyle;

  @override
  Future<int?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required Offset globalPosition,
    required FdDetachedTabWindowBuilder windowBuilder,
  }) async {
    return openWindow(
      (context, publicId) => windowBuilder(context, tab),
      parentContext: parentContext,
      options: WindowOptions(
        title: tab.title,
        size: initialSize,
        minimumSize: minimumSize,
        alignment: Alignment.topCenter,
        titleBarStyle: titleBarStyle,
      ),
    );
  }
}
