import 'package:flutter/foundation.dart';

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
final class AppWorkspaceTab<T> {
  const AppWorkspaceTab({
    required this.identity,
    required this.sessionIdentity,
    required this.title,
    required this.sourceId,
    required this.source,
  });

  final AppWorkspaceTabIdentity identity;
  final AppSessionIdentity sessionIdentity;
  final String title;
  final String sourceId;
  final T source;
}

/// Coordinates package-owned tabs with host-owned detached windows.
///
/// The host remains responsible for creating and closing native windows. This
/// controller owns only tab order, selection, and the stable session identity
/// shared by the source tab and detached window.
final class AppTabbedWorkspaceController<T> extends ChangeNotifier {
  AppTabbedWorkspaceController({
    AppDetachableSessionRegistry<T>? sessionRegistry,
  }) : sessions = sessionRegistry ?? AppDetachableSessionRegistry<T>(),
       _ownsSessionRegistry = sessionRegistry == null;

  final AppDetachableSessionRegistry<T> sessions;
  final bool _ownsSessionRegistry;
  final List<AppWorkspaceTabIdentity> _order = <AppWorkspaceTabIdentity>[];
  final Map<AppWorkspaceTabIdentity, AppWorkspaceTab<T>> _tabs =
      <AppWorkspaceTabIdentity, AppWorkspaceTab<T>>{};
  final Map<AppSessionIdentity, AppWorkspaceTab<T>> _detached =
      <AppSessionIdentity, AppWorkspaceTab<T>>{};

  AppWorkspaceTabIdentity? _selectedTabIdentity;

  List<AppWorkspaceTab<T>> get tabs =>
      List<AppWorkspaceTab<T>>.unmodifiable(_order.map((id) => _tabs[id]!));

  Iterable<AppDetachableSession<T>> get detachedSessions => _detached.keys
      .map((identity) => sessions[identity]!)
      .where((session) => session.attachment == AppSessionAttachment.detached);

  AppWorkspaceTabIdentity? get selectedTabIdentity => _selectedTabIdentity;

  AppWorkspaceTab<T>? get selectedTab =>
      _selectedTabIdentity == null ? null : _tabs[_selectedTabIdentity];

  AppWorkspaceTab<T> openTab({
    required AppWorkspaceTabIdentity tabIdentity,
    required AppSessionIdentity sessionIdentity,
    required String title,
    required String sourceId,
    required T source,
    bool select = true,
  }) {
    final tab = AppWorkspaceTab<T>(
      identity: tabIdentity,
      sessionIdentity: sessionIdentity,
      title: title,
      sourceId: sourceId,
      source: source,
    );
    if (!_tabs.containsKey(tabIdentity)) _order.add(tabIdentity);
    _tabs[tabIdentity] = tab;
    _detached.remove(sessionIdentity);
    sessions.attach(
      identity: sessionIdentity,
      sourceId: sourceId,
      source: source,
    );
    if (select || _selectedTabIdentity == null) {
      _selectedTabIdentity = tabIdentity;
    }
    notifyListeners();
    return tab;
  }

  bool selectTab(AppWorkspaceTabIdentity identity) {
    if (!_tabs.containsKey(identity)) return false;
    if (_selectedTabIdentity == identity) return true;
    _selectedTabIdentity = identity;
    notifyListeners();
    return true;
  }

  AppDetachableSession<T>? detachTab(AppWorkspaceTabIdentity identity) {
    final tab = _tabs.remove(identity);
    if (tab == null) return null;

    final removedIndex = _order.indexOf(identity);
    _order.remove(identity);
    _detached[tab.sessionIdentity] = tab;
    sessions.detach(tab.sessionIdentity);
    sessions.removeSource(tab.sourceId);

    if (_selectedTabIdentity == identity) {
      if (_order.isEmpty) {
        _selectedTabIdentity = null;
      } else {
        final nextIndex = removedIndex.clamp(0, _order.length - 1).toInt();
        _selectedTabIdentity = _order[nextIndex];
      }
    }
    notifyListeners();
    return sessions[tab.sessionIdentity];
  }

  AppWorkspaceTab<T>? reattachWindow({
    required AppSessionIdentity sessionIdentity,
    required AppWorkspaceTabIdentity tabIdentity,
    required String sourceId,
    required T source,
    bool select = true,
  }) {
    final detachedTab = _detached.remove(sessionIdentity);
    if (detachedTab == null) return null;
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
    );
    _tabs[tabIdentity] = tab;
    _order.add(tabIdentity);
    if (select || _selectedTabIdentity == null) {
      _selectedTabIdentity = tabIdentity;
    }
    notifyListeners();
    return tab;
  }

  bool closeDetachedWindow(AppSessionIdentity identity) {
    if (!_detached.containsKey(identity)) return false;
    if (!sessions.closeDetachedWindow(identity)) return false;
    _detached.remove(identity);
    notifyListeners();
    return true;
  }

  bool closeTab(AppWorkspaceTabIdentity identity) {
    final tab = _tabs.remove(identity);
    if (tab == null) return false;
    final removedIndex = _order.indexOf(identity);
    _order.remove(identity);

    sessions.detach(tab.sessionIdentity);
    sessions.closeDetachedWindow(tab.sessionIdentity);

    if (_selectedTabIdentity == identity) {
      if (_order.isEmpty) {
        _selectedTabIdentity = null;
      } else {
        final nextIndex = removedIndex.clamp(0, _order.length - 1).toInt();
        _selectedTabIdentity = _order[nextIndex];
      }
    }
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    if (_ownsSessionRegistry) sessions.dispose();
    super.dispose();
  }
}
