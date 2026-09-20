import 'dart:async';

import 'package:multiview_desktop/multiview_desktop.dart';

final class FdMultiviewLifecycleRegistry {
  FdMultiviewLifecycleRegistry._();

  static final FdMultiviewLifecycleRegistry instance =
      FdMultiviewLifecycleRegistry._();

  final Map<int, Completer<void>> _closedCompleters =
      <int, Completer<void>>{};
  final Set<int> _closedIds = <int>{};

  late final WindowObserver observer = _FdWindowObserver(this);

  Future<void> closed(int viewId) {
    if (_closedIds.contains(viewId)) return Future<void>.value();
    return (_closedCompleters[viewId] ??= Completer<void>()).future;
  }

  void markOpened(int viewId) {
    _closedIds.remove(viewId);
    _closedCompleters.putIfAbsent(viewId, Completer<void>.new);
  }

  void markClosed(int viewId) {
    _closedIds.add(viewId);
    final completer = _closedCompleters.remove(viewId);
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }
}

final class _FdWindowObserver extends WindowObserver {
  _FdWindowObserver(this.registry);

  final FdMultiviewLifecycleRegistry registry;

  @override
  void onWindowOpened(int viewId, {int? parentViewId}) {
    registry.markOpened(viewId);
  }

  @override
  void onWindowClosed(int viewId) {
    registry.markClosed(viewId);
  }
}
