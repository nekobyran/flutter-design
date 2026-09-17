import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'fd_tab_controller.dart';
import 'fd_tab_tear_off.dart';
import 'fd_workspace_tab.dart';

@immutable
class FdDetachedTabRecord {
  const FdDetachedTabRecord({
    required this.tab,
    required this.windowId,
    required this.backend,
    required this.source,
    required this.sourceIndex,
  });

  final FdWorkspaceTab tab;
  final int windowId;
  final FdTabTearOffBackend backend;
  final FdTabController source;
  final int sourceIndex;
}

/// Coordinates tab ownership changes as a transaction.
///
/// The source tab is removed only after the detached FlutterView has been
/// created successfully. A failed window creation therefore leaves the source
/// workspace unchanged. Reattaching restores the same durable [FdTabSession]
/// after closing the detached OS window.
class FdTabTransferCoordinator extends ChangeNotifier {
  final Map<String, FdDetachedTabRecord> _detached =
      <String, FdDetachedTabRecord>{};

  List<FdDetachedTabRecord> get detached =>
      List<FdDetachedTabRecord>.unmodifiable(_detached.values);

  FdDetachedTabRecord? recordFor(String tabId) => _detached[tabId];

  Future<FdDetachedTabRecord?> detach({
    required BuildContext parentContext,
    required FdTabController source,
    required String tabId,
    required Offset globalPosition,
    required FdTabTearOffBackend backend,
    required FdDetachedTabWindowBuilder windowBuilder,
  }) async {
    if (_detached.containsKey(tabId)) return _detached[tabId];

    final sourceIndex = source.tabs.indexWhere((tab) => tab.id == tabId);
    if (sourceIndex < 0) return null;
    final tab = source.tabs[sourceIndex];

    final windowId = await backend.openDetachedTab(
      parentContext: parentContext,
      tab: tab,
      globalPosition: globalPosition,
      windowBuilder: windowBuilder,
    );
    if (windowId == null) return null;

    final removed = source.remove(tabId);
    if (removed == null) {
      await backend.closeDetachedTab(windowId);
      return null;
    }

    final record = FdDetachedTabRecord(
      tab: removed,
      windowId: windowId,
      backend: backend,
      source: source,
      sourceIndex: sourceIndex,
    );
    _detached[tabId] = record;
    removed.session.didMoveHost();
    notifyListeners();
    return record;
  }

  Future<bool> reattach(
    String tabId, {
    FdTabController? target,
    int? index,
    bool select = true,
  }) async {
    final record = _detached[tabId];
    if (record == null) return false;

    try {
      await record.backend.closeDetachedTab(record.windowId);
    } catch (_) {
      return false;
    }

    _detached.remove(tabId);
    final destination = target ?? record.source;
    destination.restore(
      record.tab,
      index: index ?? record.sourceIndex,
      select: select,
    );
    record.tab.session.didMoveHost();
    notifyListeners();
    return true;
  }

  /// Releases a detached tab after its window has already been permanently
  /// closed by the user or platform.
  ///
  /// Set [disposeSession] only if the product owns the session lifecycle here.
  bool release(String tabId, {bool disposeSession = false}) {
    final record = _detached.remove(tabId);
    if (record == null) return false;
    if (disposeSession) record.tab.session.dispose();
    notifyListeners();
    return true;
  }
}
