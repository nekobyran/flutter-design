import 'package:flutter/foundation.dart';

/// Whether a package-owned session is hosted in the source view, a detached
/// window, or has completed its lifecycle.
enum AppSessionAttachment { attached, detached, closed }

@immutable
final class AppSessionIdentity {
  const AppSessionIdentity(this.value);

  final String value;

  @override
  bool operator ==(Object other) =>
      other is AppSessionIdentity && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'AppSessionIdentity($value)';
}

/// A stable session object whose identity survives source removal and reattach.
final class AppDetachableSession<T> extends ChangeNotifier {
  factory AppDetachableSession({
    required AppSessionIdentity identity,
    required String sourceId,
    required T source,
  }) => AppDetachableSession._(
    identity: identity,
    sourceId: sourceId,
    source: source,
  );

  AppDetachableSession._({
    required this.identity,
    required this._sourceId,
    required this._source,
  });

  final AppSessionIdentity identity;
  String _sourceId;
  T? _source;
  AppSessionAttachment _attachment = AppSessionAttachment.attached;

  String get sourceId => _sourceId;
  T? get source => _source;
  AppSessionAttachment get attachment => _attachment;
  bool get sourceAvailable => _source != null;

  void detach() {
    if (_attachment == AppSessionAttachment.closed) return;
    _attachment = AppSessionAttachment.detached;
    notifyListeners();
  }

  void markSourceRemoved() {
    if (_attachment == AppSessionAttachment.closed || _source == null) return;
    _source = null;
    notifyListeners();
  }

  void reattach({required String sourceId, required T source}) {
    if (_attachment == AppSessionAttachment.closed) return;
    _sourceId = sourceId;
    _source = source;
    _attachment = AppSessionAttachment.attached;
    notifyListeners();
  }

  void closeDetachedWindow() {
    if (_attachment != AppSessionAttachment.detached) return;
    close();
  }

  void close() {
    if (_attachment == AppSessionAttachment.closed) return;
    _attachment = AppSessionAttachment.closed;
    _source = null;
    notifyListeners();
  }
}

/// Owns detachable sessions without coupling consumers to a window plugin.
final class AppDetachableSessionRegistry<T> extends ChangeNotifier {
  final Map<AppSessionIdentity, AppDetachableSession<T>> _sessions =
      <AppSessionIdentity, AppDetachableSession<T>>{};

  Iterable<AppDetachableSession<T>> get sessions => _sessions.values;

  AppDetachableSession<T>? operator [](AppSessionIdentity identity) =>
      _sessions[identity];

  AppDetachableSession<T> attach({
    required AppSessionIdentity identity,
    required String sourceId,
    required T source,
  }) {
    final existing = _sessions[identity];
    if (existing != null) {
      existing.reattach(sourceId: sourceId, source: source);
      notifyListeners();
      return existing;
    }
    final session = AppDetachableSession<T>(
      identity: identity,
      sourceId: sourceId,
      source: source,
    );
    _sessions[identity] = session;
    notifyListeners();
    return session;
  }

  void detach(AppSessionIdentity identity) {
    _sessions[identity]?.detach();
    notifyListeners();
  }

  void removeSource(String sourceId) {
    for (final session in _sessions.values) {
      if (session.sourceId == sourceId) session.markSourceRemoved();
    }
    notifyListeners();
  }

  AppDetachableSession<T>? reattach({
    required AppSessionIdentity identity,
    required String sourceId,
    required T source,
  }) {
    final session = _sessions[identity];
    if (session == null) return null;
    session.reattach(sourceId: sourceId, source: source);
    notifyListeners();
    return session;
  }

  bool closeDetachedWindow(AppSessionIdentity identity) {
    final session = _sessions[identity];
    if (session == null ||
        session.attachment != AppSessionAttachment.detached) {
      return false;
    }
    session.closeDetachedWindow();
    _sessions.remove(identity);
    notifyListeners();
    return true;
  }

  bool close(AppSessionIdentity identity) {
    final session = _sessions.remove(identity);
    if (session == null) return false;
    session.close();
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    for (final session in _sessions.values) {
      session.dispose();
    }
    _sessions.clear();
    super.dispose();
  }
}
