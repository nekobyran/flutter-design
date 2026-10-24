import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_escape_dispatcher.dart';
import 'platform/web_viewport_insets_stub.dart'
    if (dart.library.js_interop) 'platform/web_viewport_insets_web.dart';
import 'web_viewport_scope.dart';
import 'window_chrome.dart';

/// Reusable Windows/desktop application shell.
///
/// It centralizes the custom Windows chrome and the layered Escape contract so
/// feature pages do not recreate platform behavior independently.
class AppWindowsShell extends StatelessWidget {
  const AppWindowsShell({
    super.key,
    required this.navigatorKey,
    required this.title,
    required this.child,
    required this.closeTopTransientLayer,
    this.onRootEscape,
    this.editableTextConsumesEscape = true,
    this.nativeMaterialVisible = false,
    this.materialAnimation,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final String title;
  final Widget child;
  final AppEscapeHandler closeTopTransientLayer;
  final VoidCallback? onRootEscape;
  final bool editableTextConsumesEscape;

  /// Forwarded to [WindowChrome]; see its documentation for the gating rule.
  final bool nativeMaterialVisible;
  final Animation<double>? materialAnimation;

  @override
  Widget build(BuildContext context) {
    final escapeDispatcher = AppEscapeDispatcher(
      navigatorKey: navigatorKey,
      closeTopTransientLayer: closeTopTransientLayer,
      onRootEscape: onRootEscape,
      editableTextConsumesEscape: editableTextConsumesEscape,
    );

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape):
            escapeDispatcher.dispatch,
      },
      child: _shellFocus(
        WindowChrome(
          title: title,
          nativeMaterialVisible: nativeMaterialVisible,
          materialAnimation: materialAnimation,
          child: child,
        ),
      ),
    );
  }

  Widget _shellFocus(Widget child) => kIsWeb
      ? _WebShellFocus(child: child)
      : Focus(autofocus: true, child: child);
}

// Flutter's Web engine synchronously dispatches view focus. In a
// MaterialApp.builder shell, both shell and Navigator autofocus can ask the
// reading-order policy for geometry before the initial layout (#193287).
// Keep the focus subtree inactive for that one frame, then restore normal
// autofocus, traversal and shortcut handling on the already laid-out tree.
class _WebShellFocus extends StatefulWidget {
  const _WebShellFocus({required this.child});

  final Widget child;

  @override
  State<_WebShellFocus> createState() => _WebShellFocusState();
}

class _WebShellFocusState extends State<_WebShellFocus> {
  bool _laidOut = false;
  late final WebViewportInsets _viewportInsets;

  @override
  void initState() {
    super.initState();
    _viewportInsets = WebViewportInsets();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _laidOut = true);
    });
  }

  @override
  void dispose() {
    _viewportInsets.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WebViewportScope(
    bottomInset: _viewportInsets,
    child: Focus(
      autofocus: _laidOut,
      canRequestFocus: _laidOut,
      descendantsAreFocusable: _laidOut,
      descendantsAreTraversable: _laidOut,
      child: widget.child,
    ),
  );
}
