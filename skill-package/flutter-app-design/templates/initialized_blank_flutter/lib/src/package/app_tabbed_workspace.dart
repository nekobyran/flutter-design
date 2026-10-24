import 'dart:async';

import 'package:flutter/foundation.dart';

import '../theme/app_ui_tokens.dart';
import 'app_detachable_session.dart';

@immutable
final class AppWorkspaceTabIdentity {
  const AppWorkspaceTabIdentity(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is AppWorkspaceTabIdentity && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'AppWorkspaceTabIdentity($value)';
}

@immutable
final class AppWorkspaceHostIdentity {
  const AppWorkspaceHostIdentity(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is AppWorkspaceHostIdentity && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'AppWorkspaceHostIdentity($value)';
}

@immutable
final class AppWorkspaceTransferIdentity {
  const AppWorkspaceTransferIdentity(this.value);

  final int value;

  @override
  bool operator ==(Object other) =>
      other is AppWorkspaceTransferIdentity && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'AppWorkspaceTransferIdentity($value)';
}

@immutable
final class AppWorkspaceWindowSize {
  const AppWorkspaceWindowSize({required this.width, required this.height});

  static const windowsDefault = AppWorkspaceWindowSize(
    width: AppUiTokens.windowsDefaultWidth,
    height: AppUiTokens.windowsDefaultHeight,
  );

  final double width;
  final double height;

  AppWorkspaceWindowSize clampTo(AppWorkspaceWindowConstraints constraints) {
    return AppWorkspaceWindowSize(
      width: width < constraints.minimumWidth
          ? constraints.minimumWidth
          : width,
      height: height < constraints.minimumHeight
          ? constraints.minimumHeight
          : height,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppWorkspaceWindowSize &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(width, height);
}

@immutable
final class AppWorkspaceWindowConstraints {
  const AppWorkspaceWindowConstraints({
    this.minimumWidth = AppUiTokens.windowsMinimumWidth,
    this.minimumHeight = AppUiTokens.windowsMinimumHeight,
  }) : assert(minimumWidth > 0),
       assert(minimumHeight > 0);

  final double minimumWidth;
  final double minimumHeight;
}

@immutable
final class AppWorkspaceTab<T> {
  const AppWorkspaceTab({
    required this.identity,
    required this.sessionIdentity,
    required this.title,
    required this.sourceId,
    required this.source,
    this.hasUnsavedChanges = false,
  });

  final AppWorkspaceTabIdentity identity;
  final AppSessionIdentity sessionIdentity;
  final String title;
  final String sourceId;
  final T source;
  final bool hasUnsavedChanges;

  AppWorkspaceTab<T> copyWith({
    String? title,
    String? sourceId,
    T? source,
    bool? hasUnsavedChanges,
  }) {
    return AppWorkspaceTab<T>(
      identity: identity,
      sessionIdentity: sessionIdentity,
      title: title ?? this.title,
      sourceId: sourceId ?? this.sourceId,
      source: source ?? this.source,
      hasUnsavedChanges: hasUnsavedChanges ?? this.hasUnsavedChanges,
    );
  }
}

enum AppWorkspaceTransferPhase {
  reserve,
  openPendingHost,
  sourceRemove,
  attach,
  rollback,
  committed,
}

enum AppWorkspaceFailureCode {
  controllerDisposed,
  tabNotFound,
  sessionNotFound,
  detachedSessionNotFound,
  duplicateTabIdentity,
  duplicateSessionIdentity,
  duplicateSourceId,
  invalidSelectedIdentity,
  duplicateTarget,
  hostTargetMismatch,
  transferInProgress,
  invalidReorderIndex,
  closeVetoed,
  closeGuardFailed,
  hostOpenFailed,
  hostAttachFailed,
  hostCloseVetoed,
  hostCloseFailed,
}

enum AppWorkspaceCloseReason {
  tab,
  detachedWindow,
  reattach,
  applicationShutdown,
}

typedef AppWorkspaceCloseGuard<T> =
    FutureOr<bool> Function(
      AppWorkspaceTab<T> tab,
      AppWorkspaceCloseReason reason,
    );

typedef AppWorkspaceSourceDisposer<T> = void Function(T source);

@immutable
final class AppWorkspaceOperationResult<V> {
  const AppWorkspaceOperationResult._({
    required this.isSuccess,
    this.value,
    this.failureCode,
    this.phase,
    this.error,
    this.rollbackError,
  });

  const AppWorkspaceOperationResult.success(V value)
    : this._(isSuccess: true, value: value);

  const AppWorkspaceOperationResult.failure(
    AppWorkspaceFailureCode failureCode, {
    AppWorkspaceTransferPhase? phase,
    Object? error,
    Object? rollbackError,
  }) : this._(
         isSuccess: false,
         failureCode: failureCode,
         phase: phase,
         error: error,
         rollbackError: rollbackError,
       );

  final bool isSuccess;
  final V? value;
  final AppWorkspaceFailureCode? failureCode;
  final AppWorkspaceTransferPhase? phase;
  final Object? error;
  final Object? rollbackError;
}

final class AppWorkspaceStateException implements Exception {
  const AppWorkspaceStateException(this.code, this.message);

  final AppWorkspaceFailureCode code;
  final String message;

  @override
  String toString() => 'AppWorkspaceStateException($code, $message)';
}

@immutable
final class AppWorkspacePendingHostRequest<T> {
  const AppWorkspacePendingHostRequest({
    required this.transferIdentity,
    required this.targetIdentity,
    required this.tab,
    required this.windowSize,
    required this.constraints,
  });

  final AppWorkspaceTransferIdentity transferIdentity;
  final AppWorkspaceHostIdentity targetIdentity;
  final AppWorkspaceTab<T> tab;
  final AppWorkspaceWindowSize windowSize;
  final AppWorkspaceWindowConstraints constraints;
}

@immutable
final class AppWorkspacePendingHost {
  const AppWorkspacePendingHost({required this.identity, this.token});

  final AppWorkspaceHostIdentity identity;
  final Object? token;
}

abstract interface class AppWorkspaceWindowHost<T> {
  Future<AppWorkspacePendingHost> openPendingHost(
    AppWorkspacePendingHostRequest<T> request,
  );

  Future<void> attachPendingHost(
    AppWorkspacePendingHost pendingHost,
    AppWorkspacePendingHostRequest<T> request,
  );

  Future<bool> requestCloseHost(
    AppWorkspacePendingHost host,
    AppWorkspaceCloseReason reason,
  );

  Future<void> rollbackPendingHost(AppWorkspacePendingHost host);

  Future<void> disposeHost(AppWorkspacePendingHost host);
}

@immutable
final class AppWorkspaceDetachReceipt<T> {
  const AppWorkspaceDetachReceipt({
    required this.session,
    required this.host,
    required this.transferIdentity,
  });

  final AppDetachableSession<T> session;
  final AppWorkspacePendingHost host;
  final AppWorkspaceTransferIdentity transferIdentity;
}

@immutable
final class AppWorkspaceReorderReceipt {
  const AppWorkspaceReorderReceipt({
    required this.fromIndex,
    required this.toIndex,
    required this.changed,
  });

  final int fromIndex;
  final int toIndex;
  final bool changed;
}

final class _DetachedHostRecord<T> {
  const _DetachedHostRecord({
    required this.hostPort,
    required this.pendingHost,
  });

  final AppWorkspaceWindowHost<T> hostPort;
  final AppWorkspacePendingHost pendingHost;
}

/// Coordinates package-owned tabs with host-owned detached windows.
///
/// Ownership transfer is transactional: a target is reserved first, the host is
/// opened in a pending state while the source still owns the tab, the source is
/// then removed, and the pending host is attached. Any pre-commit failure
/// restores the original source state before the target reservation is released.
final class AppTabbedWorkspaceController<T> extends ChangeNotifier {
  AppTabbedWorkspaceController({
    AppDetachableSessionRegistry<T>? sessionRegistry,
    Iterable<AppWorkspaceTab<T>> initialTabs = const [],
    AppWorkspaceTabIdentity? selectedTabIdentity,
    this.closeGuard,
    this.sourceDisposer,
  }) : sessions = sessionRegistry ?? AppDetachableSessionRegistry<T>(),
       _ownsSessionRegistry = sessionRegistry == null {
    _restoreInitialState(initialTabs, selectedTabIdentity);
  }

  final AppDetachableSessionRegistry<T> sessions;
  final bool _ownsSessionRegistry;
  final AppWorkspaceCloseGuard<T>? closeGuard;
  final AppWorkspaceSourceDisposer<T>? sourceDisposer;

  final List<AppWorkspaceTabIdentity> _order = <AppWorkspaceTabIdentity>[];
  final Map<AppWorkspaceTabIdentity, AppWorkspaceTab<T>> _tabs =
      <AppWorkspaceTabIdentity, AppWorkspaceTab<T>>{};
  final Map<AppSessionIdentity, AppWorkspaceTab<T>> _detached =
      <AppSessionIdentity, AppWorkspaceTab<T>>{};
  final Map<AppSessionIdentity, _DetachedHostRecord<T>> _hostsBySession =
      <AppSessionIdentity, _DetachedHostRecord<T>>{};
  final Map<AppSessionIdentity, _DetachedHostRecord<T>> _pendingHosts =
      <AppSessionIdentity, _DetachedHostRecord<T>>{};
  final Set<AppWorkspaceHostIdentity> _reservedTargets =
      <AppWorkspaceHostIdentity>{};
  final Set<AppWorkspaceHostIdentity> _committedTargets =
      <AppWorkspaceHostIdentity>{};
  final Set<AppSessionIdentity> _activeTransfers = <AppSessionIdentity>{};
  final Set<AppWorkspaceTabIdentity> _activeTabTransfers =
      <AppWorkspaceTabIdentity>{};

  final Set<AppSessionIdentity> _disposedSources = <AppSessionIdentity>{};

  AppWorkspaceTabIdentity? _selectedTabIdentity;
  int _nextTransferIdentity = 1;
  bool _isDisposed = false;

  List<AppWorkspaceTab<T>> get tabs =>
      List<AppWorkspaceTab<T>>.unmodifiable(_order.map((id) => _tabs[id]!));

  Iterable<AppDetachableSession<T>> get detachedSessions sync* {
    for (final identity in _detached.keys) {
      final session = sessions[identity];
      if (session?.attachment == AppSessionAttachment.detached) {
        yield session!;
      }
    }
  }

  AppWorkspaceTabIdentity? get selectedTabIdentity => _selectedTabIdentity;

  AppWorkspaceTab<T>? get selectedTab =>
      _selectedTabIdentity == null ? null : _tabs[_selectedTabIdentity];

  bool get isDisposed => _isDisposed;

  AppWorkspaceOperationResult<AppWorkspaceTab<T>> openTab({
    required AppWorkspaceTabIdentity tabIdentity,
    required AppSessionIdentity sessionIdentity,
    required String title,
    required String sourceId,
    required T source,
    bool select = true,
    bool hasUnsavedChanges = false,
  }) {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    if (_tabs.containsKey(tabIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.duplicateTabIdentity,
      );
    }
    if (_sessionIdentityInUse(sessionIdentity) ||
        sessions[sessionIdentity] != null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.duplicateSessionIdentity,
      );
    }
    if (_sourceIdInUse(sourceId)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.duplicateSourceId,
      );
    }

    final tab = AppWorkspaceTab<T>(
      identity: tabIdentity,
      sessionIdentity: sessionIdentity,
      title: title,
      sourceId: sourceId,
      source: source,
      hasUnsavedChanges: hasUnsavedChanges,
    );
    _order.add(tabIdentity);
    _tabs[tabIdentity] = tab;
    sessions.attach(
      identity: sessionIdentity,
      sourceId: sourceId,
      source: source,
    );
    if (select || _selectedTabIdentity == null) {
      _selectedTabIdentity = tabIdentity;
    }
    notifyListeners();
    return AppWorkspaceOperationResult.success(tab);
  }

  bool selectTab(AppWorkspaceTabIdentity identity) {
    if (_isDisposed || !_tabs.containsKey(identity)) return false;
    if (_selectedTabIdentity == identity) return true;
    _selectedTabIdentity = identity;
    notifyListeners();
    return true;
  }

  AppWorkspaceOperationResult<AppWorkspaceTab<T>> setTabUnsaved(
    AppWorkspaceTabIdentity identity,
    bool hasUnsavedChanges,
  ) {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    final attached = _tabs[identity];
    if (attached != null) {
      if (_activeTransfers.contains(attached.sessionIdentity)) {
        return const AppWorkspaceOperationResult.failure(
          AppWorkspaceFailureCode.transferInProgress,
        );
      }
      final updated = attached.copyWith(hasUnsavedChanges: hasUnsavedChanges);

      _tabs[identity] = updated;
      notifyListeners();
      return AppWorkspaceOperationResult.success(updated);
    }

    AppSessionIdentity? detachedIdentity;
    AppWorkspaceTab<T>? detachedTab;
    for (final entry in _detached.entries) {
      if (entry.value.identity == identity) {
        detachedIdentity = entry.key;
        detachedTab = entry.value;
        break;
      }
    }
    if (detachedIdentity == null || detachedTab == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.tabNotFound,
      );
    }
    if (_activeTransfers.contains(detachedIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
      );
    }
    final updated = detachedTab.copyWith(hasUnsavedChanges: hasUnsavedChanges);

    _detached[detachedIdentity] = updated;
    notifyListeners();
    return AppWorkspaceOperationResult.success(updated);
  }

  AppWorkspaceOperationResult<AppWorkspaceReorderReceipt> reorderTab(
    AppWorkspaceTabIdentity identity,
    int targetIndex,
  ) {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    final tab = _tabs[identity];
    if (tab == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.tabNotFound,
      );
    }
    if (_activeTransfers.contains(tab.sessionIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
      );
    }
    if (targetIndex < 0 || targetIndex >= _order.length) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.invalidReorderIndex,
      );
    }
    final fromIndex = _order.indexOf(identity);
    if (fromIndex == targetIndex) {
      return AppWorkspaceOperationResult.success(
        AppWorkspaceReorderReceipt(
          fromIndex: fromIndex,
          toIndex: targetIndex,
          changed: false,
        ),
      );
    }
    _order.removeAt(fromIndex);
    _order.insert(targetIndex, identity);
    notifyListeners();
    return AppWorkspaceOperationResult.success(
      AppWorkspaceReorderReceipt(
        fromIndex: fromIndex,
        toIndex: targetIndex,
        changed: true,
      ),
    );
  }

  Future<AppWorkspaceOperationResult<AppWorkspaceDetachReceipt<T>>>
  detachTabToWindow({
    required AppWorkspaceTabIdentity tabIdentity,
    required AppWorkspaceHostIdentity targetIdentity,
    required AppWorkspaceWindowHost<T> host,
    AppWorkspaceWindowSize requestedWindowSize =
        AppWorkspaceWindowSize.windowsDefault,
    AppWorkspaceWindowConstraints constraints =
        const AppWorkspaceWindowConstraints(),
  }) async {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
        phase: AppWorkspaceTransferPhase.reserve,
      );
    }
    if (_activeTabTransfers.contains(tabIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
        phase: AppWorkspaceTransferPhase.reserve,
      );
    }
    final tab = _tabs[tabIdentity];
    if (tab == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.tabNotFound,
        phase: AppWorkspaceTransferPhase.reserve,
      );
    }

    final session = sessions[tab.sessionIdentity];
    if (session == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.sessionNotFound,
        phase: AppWorkspaceTransferPhase.reserve,
      );
    }
    if (_activeTransfers.contains(tab.sessionIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
        phase: AppWorkspaceTransferPhase.reserve,
      );
    }
    if (_reservedTargets.contains(targetIdentity) ||
        _committedTargets.contains(targetIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.duplicateTarget,
        phase: AppWorkspaceTransferPhase.reserve,
      );
    }

    final transferIdentity = AppWorkspaceTransferIdentity(
      _nextTransferIdentity++,
    );
    final originalIndex = _order.indexOf(tabIdentity);
    final originalSelectedIdentity = _selectedTabIdentity;
    final request = AppWorkspacePendingHostRequest<T>(
      transferIdentity: transferIdentity,
      targetIdentity: targetIdentity,
      tab: tab,
      windowSize: requestedWindowSize.clampTo(constraints),
      constraints: constraints,
    );

    _activeTransfers.add(tab.sessionIdentity);
    _activeTabTransfers.add(tab.identity);
    _reservedTargets.add(targetIdentity);

    AppWorkspacePendingHost pendingHost;
    try {
      pendingHost = await host.openPendingHost(request);
    } catch (error) {
      _releaseReservation(
        tab.sessionIdentity,
        targetIdentity,
        tabIdentity: tab.identity,
      );
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostOpenFailed,
        phase: AppWorkspaceTransferPhase.openPendingHost,
        error: error,
      );
    }

    if (_isDisposed) {
      final rollbackError = await _tryRollbackHost(host, pendingHost);
      _releaseReservation(
        tab.sessionIdentity,
        targetIdentity,
        tabIdentity: tab.identity,
      );
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
        phase: AppWorkspaceTransferPhase.rollback,
        rollbackError: rollbackError,
      );
    }

    if (pendingHost.identity != targetIdentity) {
      final rollbackError = await _tryRollbackHost(host, pendingHost);
      _releaseReservation(
        tab.sessionIdentity,
        targetIdentity,
        tabIdentity: tab.identity,
      );
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostTargetMismatch,
        phase: AppWorkspaceTransferPhase.openPendingHost,
        rollbackError: rollbackError,
      );
    }

    _pendingHosts[tab.sessionIdentity] = _DetachedHostRecord<T>(
      hostPort: host,
      pendingHost: pendingHost,
    );

    _tabs.remove(tabIdentity);
    _order.remove(tabIdentity);
    _detached[tab.sessionIdentity] = tab;
    sessions.detach(tab.sessionIdentity);
    sessions.removeSource(tab.sourceId);
    _selectedTabIdentity = _selectionAfterRemoval(
      removedIdentity: tabIdentity,
      removedIndex: originalIndex,
      previousSelection: originalSelectedIdentity,
    );
    notifyListeners();

    try {
      await host.attachPendingHost(pendingHost, request);
    } catch (error) {
      if (!_isDisposed) {
        _restoreSourceAfterFailedDetach(
          tab: tab,
          originalIndex: originalIndex,
          originalSelectedIdentity: originalSelectedIdentity,
        );
      }
      final rollbackError = await _tryRollbackHost(host, pendingHost);
      _pendingHosts.remove(tab.sessionIdentity);
      _releaseReservation(
        tab.sessionIdentity,
        targetIdentity,
        tabIdentity: tab.identity,
      );
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostAttachFailed,
        phase: AppWorkspaceTransferPhase.attach,
        error: error,
        rollbackError: rollbackError,
      );
    }

    if (_isDisposed) {
      final rollbackError = await _tryRollbackHost(host, pendingHost);
      _pendingHosts.remove(tab.sessionIdentity);
      _releaseReservation(
        tab.sessionIdentity,
        targetIdentity,
        tabIdentity: tab.identity,
      );
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
        phase: AppWorkspaceTransferPhase.rollback,
        rollbackError: rollbackError,
      );
    }

    final record = _pendingHosts.remove(tab.sessionIdentity)!;
    _hostsBySession[tab.sessionIdentity] = record;
    _reservedTargets.remove(targetIdentity);
    _committedTargets.add(targetIdentity);
    _activeTransfers.remove(tab.sessionIdentity);
    _activeTabTransfers.remove(tab.identity);
    return AppWorkspaceOperationResult.success(
      AppWorkspaceDetachReceipt<T>(
        session: session,
        host: pendingHost,
        transferIdentity: transferIdentity,
      ),
    );
  }

  Future<AppWorkspaceOperationResult<AppWorkspaceTab<T>>> reattachWindow({
    required AppSessionIdentity sessionIdentity,
    required AppWorkspaceTabIdentity tabIdentity,
    required String sourceId,
    required T source,
    bool select = true,
  }) async {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    final detachedTab = _detached[sessionIdentity];
    final record = _hostsBySession[sessionIdentity];
    if (detachedTab == null || record == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.detachedSessionNotFound,
      );
    }
    if (_activeTransfers.contains(sessionIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
      );
    }
    if (_tabs.containsKey(tabIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.duplicateTabIdentity,
      );
    }
    if (_sourceIdInUse(sourceId, exceptSessionIdentity: sessionIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.duplicateSourceId,
      );
    }

    _activeTransfers.add(sessionIdentity);
    bool closed;
    try {
      closed = await record.hostPort.requestCloseHost(
        record.pendingHost,
        AppWorkspaceCloseReason.reattach,
      );
    } catch (error) {
      _activeTransfers.remove(sessionIdentity);
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostCloseFailed,
        error: error,
      );
    }
    if (_isDisposed) {
      _activeTransfers.remove(sessionIdentity);
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    if (!closed) {
      _activeTransfers.remove(sessionIdentity);
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostCloseVetoed,
      );
    }

    sessions.reattach(
      identity: sessionIdentity,
      sourceId: sourceId,
      source: source,
    );
    final tab = AppWorkspaceTab<T>(
      identity: tabIdentity,
      sessionIdentity: sessionIdentity,
      title: detachedTab.title,
      sourceId: sourceId,
      source: source,
      hasUnsavedChanges: detachedTab.hasUnsavedChanges,
    );
    _detached.remove(sessionIdentity);
    _hostsBySession.remove(sessionIdentity);
    _committedTargets.remove(record.pendingHost.identity);
    _tabs[tabIdentity] = tab;
    _order.add(tabIdentity);
    if (select || _selectedTabIdentity == null) {
      _selectedTabIdentity = tabIdentity;
    }
    _activeTransfers.remove(sessionIdentity);
    notifyListeners();
    return AppWorkspaceOperationResult.success(tab);
  }

  Future<AppWorkspaceOperationResult<void>> requestCloseTab(
    AppWorkspaceTabIdentity identity, {
    AppWorkspaceCloseReason reason = AppWorkspaceCloseReason.tab,
  }) async {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    final tab = _tabs[identity];
    if (tab == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.tabNotFound,
      );
    }
    if (_activeTransfers.contains(tab.sessionIdentity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
      );
    }

    _activeTransfers.add(tab.sessionIdentity);
    _activeTabTransfers.add(tab.identity);
    final closeResult = await _canClose(tab, reason);
    if (!closeResult.isSuccess) {
      _activeTransfers.remove(tab.sessionIdentity);
      _activeTabTransfers.remove(tab.identity);
      return closeResult;
    }
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }

    final removedIndex = _order.indexOf(identity);

    final previousSelection = _selectedTabIdentity;
    _tabs.remove(identity);
    _order.remove(identity);
    sessions.close(tab.sessionIdentity);
    _selectedTabIdentity = _selectionAfterRemoval(
      removedIdentity: identity,
      removedIndex: removedIndex,
      previousSelection: previousSelection,
    );
    _disposeSourceOnce(tab);
    _activeTransfers.remove(tab.sessionIdentity);
    _activeTabTransfers.remove(tab.identity);
    notifyListeners();
    return const AppWorkspaceOperationResult.success(null);
  }

  Future<AppWorkspaceOperationResult<void>> requestCloseDetachedWindow(
    AppSessionIdentity identity, {
    AppWorkspaceCloseReason reason = AppWorkspaceCloseReason.detachedWindow,
  }) async {
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    final tab = _detached[identity];
    final record = _hostsBySession[identity];
    if (tab == null || record == null) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.detachedSessionNotFound,
      );
    }
    if (_activeTransfers.contains(identity)) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.transferInProgress,
      );
    }

    _activeTransfers.add(identity);
    final closeResult = await _canClose(tab, reason);
    if (!closeResult.isSuccess) {
      _activeTransfers.remove(identity);
      return closeResult;
    }
    if (_isDisposed) {
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }

    bool closed;

    try {
      closed = await record.hostPort.requestCloseHost(
        record.pendingHost,
        reason,
      );
    } catch (error) {
      _activeTransfers.remove(identity);
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostCloseFailed,
        error: error,
      );
    }
    if (_isDisposed) {
      _activeTransfers.remove(identity);
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.controllerDisposed,
      );
    }
    if (!closed) {
      _activeTransfers.remove(identity);
      return const AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.hostCloseVetoed,
      );
    }

    sessions.closeDetachedWindow(identity);
    _detached.remove(identity);
    _hostsBySession.remove(identity);
    _committedTargets.remove(record.pendingHost.identity);
    _activeTransfers.remove(identity);
    _disposeSourceOnce(tab);
    notifyListeners();
    return const AppWorkspaceOperationResult.success(null);
  }

  Future<AppWorkspaceOperationResult<void>> _canClose(
    AppWorkspaceTab<T> tab,
    AppWorkspaceCloseReason reason,
  ) async {
    final guard = closeGuard;
    if (guard == null) {
      if (tab.hasUnsavedChanges) {
        return const AppWorkspaceOperationResult.failure(
          AppWorkspaceFailureCode.closeVetoed,
        );
      }
      return const AppWorkspaceOperationResult.success(null);
    }
    try {
      final allowed = await guard(tab, reason);
      if (!allowed) {
        return const AppWorkspaceOperationResult.failure(
          AppWorkspaceFailureCode.closeVetoed,
        );
      }
      return const AppWorkspaceOperationResult.success(null);
    } catch (error) {
      return AppWorkspaceOperationResult.failure(
        AppWorkspaceFailureCode.closeGuardFailed,
        error: error,
      );
    }
  }

  void _restoreInitialState(
    Iterable<AppWorkspaceTab<T>> initialTabs,
    AppWorkspaceTabIdentity? requestedSelection,
  ) {
    for (final tab in initialTabs) {
      if (_tabs.containsKey(tab.identity)) {
        throw AppWorkspaceStateException(
          AppWorkspaceFailureCode.duplicateTabIdentity,
          'Duplicate tab identity: ${tab.identity}.',
        );
      }
      if (_sessionIdentityInUse(tab.sessionIdentity) ||
          sessions[tab.sessionIdentity] != null) {
        throw AppWorkspaceStateException(
          AppWorkspaceFailureCode.duplicateSessionIdentity,
          'Duplicate session identity: ${tab.sessionIdentity}.',
        );
      }
      if (_sourceIdInUse(tab.sourceId)) {
        throw AppWorkspaceStateException(
          AppWorkspaceFailureCode.duplicateSourceId,
          'Duplicate source id: ${tab.sourceId}.',
        );
      }
      _order.add(tab.identity);
      _tabs[tab.identity] = tab;
      sessions.attach(
        identity: tab.sessionIdentity,
        sourceId: tab.sourceId,
        source: tab.source,
      );
    }

    if (requestedSelection != null && !_tabs.containsKey(requestedSelection)) {
      throw AppWorkspaceStateException(
        AppWorkspaceFailureCode.invalidSelectedIdentity,
        'Selected tab does not exist: $requestedSelection.',
      );
    }
    _selectedTabIdentity =
        requestedSelection ?? (_order.isEmpty ? null : _order.first);
  }

  bool _sessionIdentityInUse(AppSessionIdentity identity) {
    if (_detached.containsKey(identity)) return true;
    for (final tab in _tabs.values) {
      if (tab.sessionIdentity == identity) return true;
    }
    return false;
  }

  bool _sourceIdInUse(
    String sourceId, {
    AppSessionIdentity? exceptSessionIdentity,
  }) {
    for (final tab in _tabs.values) {
      if (tab.sessionIdentity != exceptSessionIdentity &&
          tab.sourceId == sourceId) {
        return true;
      }
    }
    for (final entry in _detached.entries) {
      if (entry.key != exceptSessionIdentity &&
          entry.value.sourceId == sourceId) {
        return true;
      }
    }
    return false;
  }

  AppWorkspaceTabIdentity? _selectionAfterRemoval({
    required AppWorkspaceTabIdentity removedIdentity,
    required int removedIndex,
    required AppWorkspaceTabIdentity? previousSelection,
  }) {
    if (previousSelection != removedIdentity) return previousSelection;
    if (_order.isEmpty) return null;
    final nextIndex = removedIndex.clamp(0, _order.length - 1);
    return _order[nextIndex];
  }

  void _restoreSourceAfterFailedDetach({
    required AppWorkspaceTab<T> tab,
    required int originalIndex,
    required AppWorkspaceTabIdentity? originalSelectedIdentity,
  }) {
    _detached.remove(tab.sessionIdentity);
    sessions.reattach(
      identity: tab.sessionIdentity,
      sourceId: tab.sourceId,
      source: tab.source,
    );
    _tabs[tab.identity] = tab;
    final insertionIndex = originalIndex.clamp(0, _order.length);
    _order.insert(insertionIndex, tab.identity);
    _selectedTabIdentity = originalSelectedIdentity;
    notifyListeners();
  }

  void _releaseReservation(
    AppSessionIdentity sessionIdentity,
    AppWorkspaceHostIdentity targetIdentity, {
    AppWorkspaceTabIdentity? tabIdentity,
  }) {
    _activeTransfers.remove(sessionIdentity);
    if (tabIdentity != null) _activeTabTransfers.remove(tabIdentity);
    _reservedTargets.remove(targetIdentity);
  }

  Future<Object?> _tryRollbackHost(
    AppWorkspaceWindowHost<T> host,
    AppWorkspacePendingHost pendingHost,
  ) async {
    try {
      await host.rollbackPendingHost(pendingHost);
      return null;
    } catch (error) {
      return error;
    }
  }

  void _disposeSourceOnce(AppWorkspaceTab<T> tab) {
    if (!_disposedSources.add(tab.sessionIdentity)) return;
    sourceDisposer?.call(tab.source);
  }

  void _reportHostCleanupError(
    Object error,
    StackTrace stackTrace,
    String context,
  ) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'flutter_design',
        context: ErrorDescription(context),
      ),
    );
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;

    final tabsToDispose = <AppSessionIdentity, AppWorkspaceTab<T>>{};
    for (final tab in _tabs.values) {
      tabsToDispose[tab.sessionIdentity] = tab;
    }
    tabsToDispose.addAll(_detached);
    for (final tab in tabsToDispose.values) {
      _disposeSourceOnce(tab);
      sessions.close(tab.sessionIdentity);
    }

    final pendingRecords = _pendingHosts.values.toList(growable: false);
    final committedRecords = _hostsBySession.values.toList(growable: false);
    for (final record in pendingRecords) {
      unawaited(
        record.hostPort.rollbackPendingHost(record.pendingHost).onError((
          Object error,
          StackTrace stackTrace,
        ) {
          _reportHostCleanupError(
            error,
            stackTrace,
            'while rolling back a pending workspace host during dispose',
          );
        }),
      );
    }
    for (final record in committedRecords) {
      unawaited(
        record.hostPort.disposeHost(record.pendingHost).onError((
          Object error,
          StackTrace stackTrace,
        ) {
          _reportHostCleanupError(
            error,
            stackTrace,
            'while disposing a detached workspace host',
          );
        }),
      );
    }

    _tabs.clear();
    _order.clear();
    _detached.clear();
    _pendingHosts.clear();
    _hostsBySession.clear();
    _reservedTargets.clear();
    _committedTargets.clear();
    _activeTransfers.clear();
    _activeTabTransfers.clear();
    _selectedTabIdentity = null;

    if (_ownsSessionRegistry) sessions.dispose();
    super.dispose();
  }
}
