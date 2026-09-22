import 'package:flutter/material.dart';
import 'package:multiview_desktop/multiview_desktop.dart';

import '../fd_tab_tear_off.dart';
import '../fd_workspace_tab.dart';
import '../fd_workspace_view_scope.dart';
import 'fd_multiview_lifecycle.dart';

/// Default desktop implementation for FlutterDesign tab tear-off.
///
/// The provider is intentionally hidden from the public constructor so this
/// class can move to Flutter's official windowing backend later without
/// changing application code.
class FdDesktopTabBackend implements FdTabTearOffBackend {
  const FdDesktopTabBackend({
    this.initialSize = const Size(960, 720),
    this.minimumSize = const Size(720, 560),
    this.frameless = true,
    this.wrapFramelessCaption = true,
    this.tearOffAnchor = const Offset(120, 20),
  });

  final Size initialSize;
  final Size minimumSize;
  final bool frameless;

  /// Adds the provider's standard 32dp drag caption when [frameless] is true.
  ///
  /// Set this to false only when the detached content supplies a complete
  /// custom drag/caption surface itself.
  final bool wrapFramelessCaption;

  /// Pointer offset inside the newly detached window.
  final Offset tearOffAnchor;

  @override
  Future<FdDetachedWindowHandle?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required FdDetachedTabHost host,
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
      (context, id) {
        final content = windowBuilder(context, host);
        final framed = frameless && wrapFramelessCaption
            ? Column(
                children: [
                  WindowCaption(
                    title: Text(tab.title),
                    backgroundColor: Colors.transparent,
                    brightness: Theme.of(context).brightness,
                  ),
                  Expanded(child: content),
                ],
              )
            : content;
        return FdWorkspaceViewScope(viewId: id, child: framed);
      },
      parentContext: parentContext,
      options: WindowOptions(
        title: tab.title,
        size: initialSize,
        minimumSize: minimumSize,
        alignment: Alignment.topCenter,
        backgroundColor: const Color(0x00000000),
        titleBarStyle:
            frameless ? TitleBarStyle.hidden : TitleBarStyle.normal,
      ),
    );

    final lifecycle = FdMultiviewLifecycleRegistry.instance;
    // The app-wide WindowObserver is registered before any secondary window
    // opens. Do not mark the view open again here: a user can close a newly
    // created window before openWindow() returns, and a late markOpened would
    // resurrect an already-closed lifecycle and leave handle.closed pending.
    final handle = _FdMultiviewWindowHandle(
      publicId,
      lifecycle,
      userClosable: tab.canClose,
    );

    if (!tab.canClose) {
      final detached = MultiViewDesktop.fromId(publicId);
      try {
        await detached.setPreventClose(true);
      } catch (_) {
        await handle.requestClose();
        rethrow;
      }
    }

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

    return handle;
  }
}

final class _FdMultiviewWindowHandle implements FdDetachedWindowHandle {
  _FdMultiviewWindowHandle(
    this.id,
    this.lifecycle, {
    required this.userClosable,
  });

  @override
  final int id;

  final FdMultiviewLifecycleRegistry lifecycle;
  final bool userClosable;

  @override
  Future<void> get closed => lifecycle.closed(id);

  @override
  Future<bool> requestClose() async {
    final window = MultiViewDesktop.fromId(id);
    if (!userClosable) {
      try {
        await window.setPreventClose(false);
        await window.closeWindow();
        return true;
      } catch (_) {
        try {
          await window.setPreventClose(true);
        } catch (_) {
          // Preserve the original close failure. Native guard restoration is
          // best-effort because the window may already be tearing down.
        }
        return false;
      }
    }

    if (await window.isPreventClose()) return false;
    if (!await window.isClosable()) return false;
    await window.closeWindow();
    return true;
  }
}
