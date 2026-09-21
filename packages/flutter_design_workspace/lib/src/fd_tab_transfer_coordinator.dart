import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'fd_tab_controller.dart';
import 'fd_tab_tear_off.dart';
import 'fd_workspace_tab.dart';

typedef FdDetachedTabClosedCallback = void Function(FdWorkspaceTab tab);

@immutable
class FdDetachedTabRecord {
  const FdDetachedTabRecord({
    required this.tab,
    required this.handle,
    required this.host,
    required this.source,
    required this.sourceIndex,
  });

  final FdWorkspaceTab tab;
  final FdDetachedWindowHandle handle;
  final FdDetachedTabHost host;
  final FdTabController source;
  final int sourceIndex;

  int get windowId => handle.id;
}

/// Coordinates exclusive tab ownership between workspace views.
///
/// Tear-off uses a pending detached host first. The durable session is attached
/// to the new view only after the exact source tab object has been removed.
/// Reattach reserves the destination id, detaches the session from the
/// secondary subtree, then waits for actual native window destruction before
/// restoring the tab.
class FdTabTransferCoordinator extends ChangeNotifier {
  FdTabTransferCoordinator({
    this.onDetachedTabClosed,
    this.closeTimeout = const Duration(seconds: 10),
  });

  final FdDetachedTabClosedCallback? onDetachedTabClosed;
  final Duration closeTimeout;

  final Map<String, FdDetachedTabRecord> _detached =
      <String, FdDetachedTabRecord>{};
  final Map<int, FdDetachedWindowHandle> _pendingWindows =
      <int, FdDetachedWindowHandle>{};
  final Set<String> _inFlightTabs = <String>{};
  final Set<String> _reattachingTabs = <String>{};

  List<FdDetachedTabRecord> get detached =>
      List<FdDetachedTabRecord>.unmodifiable(_detached.values);

  List<int> get pendingWindowIds =>
      List<int>.unmodifiable(_pendingWindows.keys);

  FdDetachedTabRecord? recordFor(String tabId) => _detached[tabId];

  void _notifyHostMoved(FdWorkspaceTab tab) {
    try {
      tab.session.didMoveHost();
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'flutter_design_workspace',
          context: ErrorDescription(
            'while notifying a tab session that its workspace host moved',
          ),
        ),
      );
    }
  }

  Future<FdDetachedTabRecord?> detach({
    required BuildContext parentContext,
    required FdTabController source,
    required String tabId,
    required Offset globalPosition,
    required FdTabTearOffBackend backend,
    required FdDetachedTabWindowBuilder windowBuilder,
  }) async {
    final existing = _detached[tabId];
    if (existing != null) return existing;
    if (!_inFlightTabs.add(tabId)) return null;

    FdDetachedWindowHandle? handle;
    try {
      final initialIndex = source.tabs.indexWhere((tab) => tab.id == tabId);
      if (initialIndex < 0) return null;
      final tab = source.tabs[initialIndex];
      final host = FdDetachedTabHost();

      handle = await backend.openDetachedTab(
        parentContext: parentContext,
        tab: tab,
        host: host,
        globalPosition: globalPosition,
        windowBuilder: windowBuilder,
      );
      if (handle == null) return null;

      final committedIndex = source.indexOfExact(tab);
      if (committedIndex < 0) {
        await _rollbackPendingWindow(handle);
        return null;
      }

      final removed = source.removeExactAndReserve(tab);
      if (removed == null) {
        await _rollbackPendingWindow(handle);
        return null;
      }

      final record = FdDetachedTabRecord(
        tab: removed,
        handle: handle,
        host: host,
        source: source,
        sourceIndex: committedIndex,
      );
      try {
        _detached[tabId] = record;
        host.attach(removed);
      } on Object {
        _detached.remove(tabId);
        source.restore(
          removed,
          index: committedIndex,
          select: true,
          consumeReservation: true,
        );
        await _rollbackPendingWindow(handle);
        return null;
      }
      _notifyHostMoved(removed);
      unawaited(
        handle.closed.then((_) => _handleNativeClosed(tabId, handle!)),
      );
      notifyListeners();
      return record;
    } catch (_) {
      if (handle != null) {
        await _rollbackPendingWindow(handle);
      }
      return null;
    } finally {
      _inFlightTabs.remove(tabId);
    }
  }

  Future<bool> reattach(
    String tabId, {
    FdTabController? target,
    int? index,
    bool select = true,
  }) async {
    final record = _detached[tabId];
    if (record == null) return false;

    final destination = target ?? record.source;
    final returningToSource = identical(destination, record.source);
    if (returningToSource) {
      if (!destination.isIdReserved(record.tab.id) &&
          !destination.reserveId(record.tab.id)) {
        return false;
      }
    } else if (!destination.reserveId(record.tab.id)) {
      return false;
    }

    _reattachingTabs.add(tabId);
    record.host.detach();
    var reservationConsumed = false;
    var nativeClosed = false;
    try {
      final closeRequested = await record.handle.requestClose();
      if (!closeRequested) {
        record.host.attach(record.tab);
        return false;
      }

      await record.handle.closed;
      nativeClosed = true;

      final restored = destination.restore(
        record.tab,
        index: index ?? record.sourceIndex,
        select: select,
        consumeReservation: true,
      );
      reservationConsumed = restored;
      if (!restored) {
        throw StateError('Reserved destination rejected detached tab restore.');
      }

      _detached.remove(tabId);
      if (!returningToSource) {
        record.source.releaseIdReservation(record.tab.id);
      }
      _notifyHostMoved(record.tab);
      notifyListeners();
      return true;
    } catch (_) {
      if (nativeClosed) {
        if (!returningToSource) {
          destination.releaseIdReservation(record.tab.id);
        }
        final sourceReserved = record.source.isIdReserved(record.tab.id);
        final restoredToSource = record.source.restore(
          record.tab,
          index: record.sourceIndex,
          select: true,
          consumeReservation: sourceReserved,
        );
        _detached.remove(tabId);
        if (restoredToSource) {
          _notifyHostMoved(record.tab);
        } else {
          record.source.releaseIdReservation(record.tab.id);
          onDetachedTabClosed?.call(record.tab);
        }
        notifyListeners();
        return false;
      }
      if (!record.host.isAttached && _detached.containsKey(tabId)) {
        record.host.attach(record.tab);
      }
      return false;
    } finally {
      _reattachingTabs.remove(tabId);
      if (!reservationConsumed && !returningToSource) {
        destination.releaseIdReservation(record.tab.id);
      }
    }
  }

  Future<void> _rollbackPendingWindow(
    FdDetachedWindowHandle handle,
  ) async {
    _pendingWindows[handle.id] = handle;
    notifyListeners();
    try {
      final requested = await handle.requestClose();
      if (!requested) return;
      await handle.closed.timeout(closeTimeout);
      _pendingWindows.remove(handle.id);
      notifyListeners();
    } catch (_) {
      // Keep the handle so callers can retry cleanup instead of losing
      // ownership of a native orphan window.
    }
  }

  Future<bool> retryClosePendingWindow(int windowId) async {
    final handle = _pendingWindows[windowId];
    if (handle == null) return false;
    try {
      final requested = await handle.requestClose();
      if (!requested) return false;
      await handle.closed.timeout(closeTimeout);
      _pendingWindows.remove(windowId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _handleNativeClosed(
    String tabId,
    FdDetachedWindowHandle handle,
  ) {
    if (_reattachingTabs.contains(tabId)) return;
    final record = _detached[tabId];
    if (record == null || !identical(record.handle, handle)) return;
    record.host.detach();
    _detached.remove(tabId);

    if (!record.tab.canClose) {
      final source = record.source;
      final reserved =
          source.isIdReserved(record.tab.id) || source.reserveId(record.tab.id);
      if (reserved &&
          source.restore(
            record.tab,
            index: record.sourceIndex,
            select: true,
            consumeReservation: true,
          )) {
        _notifyHostMoved(record.tab);
        notifyListeners();
        return;
      }
    }

    record.source.releaseIdReservation(record.tab.id);
    onDetachedTabClosed?.call(record.tab);
    notifyListeners();
  }

  /// Releases a detached tab after a product-specific close flow.
  ///
  /// Prefer [onDetachedTabClosed] for user-driven native close ownership.
  bool release(String tabId, {bool disposeSession = false}) {
    final record = _detached.remove(tabId);
    if (record == null) return false;
    record.host.detach();
    record.source.releaseIdReservation(record.tab.id);
    if (disposeSession) record.tab.session.dispose();
    notifyListeners();
    return true;
  }

  /// Requests closure for every detached and pending native window.
  ///
  /// Returns false when at least one window refuses or fails to close.
  Future<bool> closeAllDetached() async {
    var allClosed = true;
    var pendingChanged = false;
    final handles = <FdDetachedWindowHandle>[
      for (final record in _detached.values) record.handle,
      ..._pendingWindows.values,
    ];
    for (final handle in handles.toSet()) {
      try {
        final requested = await handle.requestClose();
        if (!requested) {
          allClosed = false;
          continue;
        }
        await handle.closed.timeout(closeTimeout);
        if (_pendingWindows.remove(handle.id) != null) {
          pendingChanged = true;
        }
      } catch (_) {
        allClosed = false;
      }
    }
    if (pendingChanged) notifyListeners();
    return allClosed;
  }
}
