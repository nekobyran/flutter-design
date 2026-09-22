import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'windows_backdrop_preference_store.dart';

@immutable
class WindowsBackdropState {
  const WindowsBackdropState({
    this.requested = false,
    this.effective = false,
    this.supported = false,
    this.reason = 'uninitialized',
  });

  final bool requested;
  final bool effective;
  final bool supported;
  final String reason;

  factory WindowsBackdropState.fromMap(Map<Object?, Object?> map) {
    return WindowsBackdropState(
      requested: map['requested'] == true,
      effective: map['effective'] == true,
      supported: map['supported'] == true,
      reason: map['reason'] is String ? map['reason']! as String : 'unknown',
    );
  }
}

/// Process-wide Windows system-backdrop controller.
///
/// Requests are serialized and duplicate in-flight values share one Future.
/// Flutter surfaces use [effective], never merely [requested], so native
/// high-contrast/RDP/composition fallback always remains opaque.
final class WindowsBackdropController extends ChangeNotifier {
  WindowsBackdropController._(this._preferenceStore);

  static final WindowsBackdropController instance =
      WindowsBackdropController._(FileWindowsBackdropPreferenceStore());

  final WindowsBackdropPreferenceStore _preferenceStore;

  static const MethodChannel _channel = MethodChannel('app/windows_backdrop');

  WindowsBackdropState _state = const WindowsBackdropState();
  bool _initialized = false;
  Future<void> _serial = Future<void>.value();
  bool? _pendingValue;
  Future<bool>? _pendingResult;
  final Map<int, bool> _viewEffective = <int, bool>{};
  final Map<int, bool> _viewClosable = <int, bool>{};

  WindowsBackdropState get state => _state;
  bool get requested => _state.requested;
  bool get effective => _state.effective;
  bool get supported => _state.supported;
  String get reason => _state.reason;

  bool effectiveForView(int? viewId) =>
      viewId == null ? _state.effective : (_viewEffective[viewId] ?? false);

  void forgetView(int viewId) {
    final removedEffective = _viewEffective.remove(viewId) != null;
    final removedClosable = _viewClosable.remove(viewId) != null;
    if (removedEffective || removedClosable) notifyListeners();
  }

  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    if (!_isWindows) {
      _state = const WindowsBackdropState(reason: 'not_windows');
      return;
    }
    _channel.setMethodCallHandler(_handleNativeCall);
    try {
      final value = await _channel.invokeMethod<Object?>('getState');
      _update(value);
      final saved = await _readSavedPreference();
      if (saved != null && saved != _state.requested) {
        await setEnabled(saved);
      }
    } on MissingPluginException {
      _state = const WindowsBackdropState(reason: 'native_bridge_unavailable');
      notifyListeners();
    } on PlatformException {
      _state = const WindowsBackdropState(reason: 'native_bridge_failed');
      notifyListeners();
    }
  }

  Future<bool> setEnabled(bool enabled) {
    if (!_isWindows) return Future<bool>.value(false);
    final pending = _pendingResult;
    if (_pendingValue == enabled && pending != null) return pending;

    final completer = Completer<bool>();
    _pendingValue = enabled;
    _pendingResult = completer.future;
    _serial = _serial.then((_) async {
      try {
        final value = await _channel.invokeMethod<Object?>(
          'setEnabled',
          <String, Object?>{'enabled': enabled},
        );
        _update(value);
        if (_state.requested == enabled) {
          await _writeSavedPreference(enabled);
        }
        await _reapplyKnownViews();
        completer.complete(enabled ? _state.effective : !_state.effective);
      } on Object {
        completer.complete(false);
      } finally {
        if (identical(_pendingResult, completer.future)) {
          _pendingResult = null;
          _pendingValue = null;
        }
      }
    });
    return completer.future;
  }

  Future<bool> applyToView(int viewId, {bool closable = true}) async {
    if (!_isWindows) return false;
    _viewClosable[viewId] = closable;
    try {
      final value = await _channel.invokeMethod<Object?>(
        'applyToView',
        <String, Object?>{'viewId': viewId, 'closable': closable},
      );
      if (value is Map<Object?, Object?>) {
        final effective = WindowsBackdropState.fromMap(value).effective;
        _viewEffective[viewId] = effective;
        notifyListeners();
        return effective;
      }
    } on Object {
      _viewEffective[viewId] = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool?> _readSavedPreference() async {
    try {
      return await _preferenceStore.readEnabled();
    } on Object {
      return null;
    }
  }

  Future<void> _writeSavedPreference(bool enabled) async {
    try {
      await _preferenceStore.writeEnabled(enabled);
    } on Object {
      // Preference persistence must never break the native fallback path.
    }
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method == 'stateChanged') {
      _update(call.arguments);
      await _reapplyKnownViews();
      return;
    }
    if (call.method == 'viewStateChanged' &&
        call.arguments is Map<Object?, Object?>) {
      final arguments = call.arguments! as Map<Object?, Object?>;
      final rawViewId = arguments['viewId'];
      if (rawViewId is int) {
        _viewEffective[rawViewId] =
            WindowsBackdropState.fromMap(arguments).effective;
        notifyListeners();
      }
    }
  }

  Future<void> _reapplyKnownViews() async {
    if (_viewEffective.isEmpty) return;
    final viewIds = _viewEffective.keys.toList(growable: false);
    for (final viewId in viewIds) {
      try {
        final value = await _channel.invokeMethod<Object?>(
          'applyToView',
          <String, Object?>{
            'viewId': viewId,
            'closable': _viewClosable[viewId] ?? true,
          },
        );
        if (value is Map<Object?, Object?>) {
          _viewEffective[viewId] =
              WindowsBackdropState.fromMap(value).effective;
        }
      } on Object {
        _viewEffective[viewId] = false;
      }
    }
    notifyListeners();
  }

  void _update(Object? value) {
    if (value is! Map<Object?, Object?>) return;
    final next = WindowsBackdropState.fromMap(value);
    if (next.requested == _state.requested &&
        next.effective == _state.effective &&
        next.supported == _state.supported &&
        next.reason == _state.reason) {
      return;
    }
    _state = next;
    notifyListeners();
  }
}
