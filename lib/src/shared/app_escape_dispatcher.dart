import 'package:flutter/material.dart';

typedef AppEscapeHandler = bool Function();

/// Shared layered Escape policy for desktop-style Flutter applications.
///
/// Escape is consumed in this order:
/// 1. the top transient overlay/menu supplied by [closeTopTransientLayer];
/// 2. the top Navigator route (including dialogs and independent pages);
/// 3. a focused editable control on the root route;
/// 4. the app-specific fallback supplied by [onRootEscape].
///
/// Returning `true` from [closeTopTransientLayer] means that layer handled the
/// key and no lower layer is touched.
class AppEscapeDispatcher {
  const AppEscapeDispatcher({
    required this.navigatorKey,
    required this.closeTopTransientLayer,
    this.onRootEscape,
    this.editableTextConsumesEscape = true,
    this.scopeContext,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final AppEscapeHandler closeTopTransientLayer;
  final VoidCallback? onRootEscape;
  final bool editableTextConsumesEscape;

  /// Optional subtree that owns this dispatcher in a multi-view isolate.
  ///
  /// When provided, focus in another Flutter view does not consume Escape for
  /// this shell.
  final BuildContext? scopeContext;

  void dispatch() {
    if (closeTopTransientLayer()) return;

    final navigator = navigatorKey.currentState;
    if (navigator?.canPop() == true) {
      navigator?.maybePop();
      return;
    }

    if (editableTextConsumesEscape && _editableTextHasPrimaryFocus()) {
      return;
    }

    onRootEscape?.call();
  }

  bool _editableTextHasPrimaryFocus() {
    final focusContext = FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) return false;
    final scope = scopeContext;
    if (scope != null && !_isWithinScope(focusContext, scope)) return false;
    return focusContext.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool _isWithinScope(BuildContext context, BuildContext scope) {
    if (identical(context, scope)) return true;
    if (context is! Element || scope is! Element) return false;
    var found = false;
    context.visitAncestorElements((ancestor) {
      if (identical(ancestor, scope)) {
        found = true;
        return false;
      }
      return true;
    });
    return found;
  }
}
