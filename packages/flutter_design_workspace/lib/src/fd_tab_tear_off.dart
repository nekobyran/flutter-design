import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'fd_workspace_tab.dart';

/// Pending host used while a detached OS window is created.
///
/// The new view is built first without the durable tab session. The coordinator
/// attaches the tab only after source ownership has been committed.
class FdDetachedTabHost extends ChangeNotifier {
  FdWorkspaceTab? _tab;

  FdWorkspaceTab? get tab => _tab;
  bool get isAttached => _tab != null;

  void attach(FdWorkspaceTab tab) {
    if (_tab != null) {
      throw StateError('Detached tab host already owns a tab.');
    }
    _tab = tab;
    notifyListeners();
  }

  FdWorkspaceTab? detach() {
    final previous = _tab;
    if (previous == null) return null;
    _tab = null;
    notifyListeners();
    return previous;
  }
}

typedef FdDetachedTabWindowBuilder = Widget Function(
  BuildContext context,
  FdDetachedTabHost host,
);

/// Provider-neutral lifecycle handle for a detached OS window.
abstract interface class FdDetachedWindowHandle {
  int get id;

  /// Requests a soft close. Returns false when native close is currently
  /// prevented or disabled.
  Future<bool> requestClose();

  /// Completes only after the native window has actually been destroyed.
  Future<void> get closed;
}

abstract interface class FdTabTearOffBackend {
  Future<FdDetachedWindowHandle?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required FdDetachedTabHost host,
    required Offset globalPosition,
    required FdDetachedTabWindowBuilder windowBuilder,
  });
}
