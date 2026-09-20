import 'package:flutter/widgets.dart';
import 'package:multiview_desktop/multiview_desktop.dart';

import 'fd_workspace_view_scope.dart';
import 'multiview/fd_multiview_lifecycle.dart';

typedef FdWorkspaceRootBuilder = Widget Function(
  BuildContext context,
  int viewId,
);

/// Starts a desktop FlutterDesign app with one engine and multiple FlutterViews.
///
/// Application code should call this wrapper instead of importing the current
/// window provider directly. The implementation can move to Flutter's official
/// desktop windowing API without changing the app entrypoint.
void runFdWorkspaceDesktopApp({
  required FdWorkspaceRootBuilder home,
  Widget Function(Widget child)? globalScope,
}) {
  runMultiApp(
    home: (context, viewId) => FdWorkspaceViewScope(
      viewId: viewId,
      child: home(context, viewId),
    ),
    globalScope: globalScope,
    config: MultiAppConfig(
      observers: <WindowObserver>[
        FdMultiviewLifecycleRegistry.instance.observer,
      ],
    ),
  );
}
