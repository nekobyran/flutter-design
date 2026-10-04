import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../motion/app_motion.dart';
import 'app_windows_backdrop_platform.dart';

/// Owns the native material and its interruptible Flutter reveal as one cycle.
///
/// Enabling arms the native material behind opaque surfaces, then reveals it.
/// Disabling finishes the opaque transition before releasing the native brush.
/// Only this worker calls the platform; changes during an await are coalesced.
class AppWindowsBackdropController extends ChangeNotifier {
  AppWindowsBackdropController({
    required TickerProvider vsync,
    required AppWindowsBackdropPlatform platform,
    bool enabled = true,
    bool dark = false,
    bool? platformAvailable,
    // The public named parameters initialize private mutable controller state.
    // ignore: prefer_initializing_formals
  }) : _platform = platform,
       // ignore: prefer_initializing_formals
       _enabled = enabled,
       // ignore: prefer_initializing_formals
       _dark = dark,
       _platformAvailable =
           platformAvailable ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows),
       _animation = AnimationController(
         vsync: vsync,
         duration: AppMotionTokens.desktopMaterial.duration,
       ) {
    progress = CurvedAnimation(
      parent: _animation,
      curve: AppMotionTokens.desktopMaterial.curve,
    );
  }

  final AppWindowsBackdropPlatform _platform;
  final bool _platformAvailable;
  final AnimationController _animation;
  late final CurvedAnimation progress;
  StreamSubscription<bool>? _activeSubscription;
  Future<void>? _work;
  bool _enabled;
  bool _dark;
  bool _appliedDark = false;
  bool _nativeRequested = false;
  bool _nativeActive = false;
  bool _nativeChanging = false;
  bool _supported = false;
  bool _disposed = false;
  bool? _reportedActive;

  bool get enabled => _enabled;
  bool get supported => _supported;

  /// Stays true during fade-out; native transparency is released at progress 0.
  bool get nativeActive => _nativeActive;

  Future<void> initialize() async {
    if (!_platformAvailable) return;
    _activeSubscription = _platform.activeChanges.distinct().listen((active) {
      if (_disposed) return;
      _reportedActive = active;
      _nativeActive = active;
      if (!active) _animation.value = 0;
      notifyListeners();
      unawaited(_drive());
    });
    // Registration can race the runner's first frame. This is the existing
    // startup boundary, not a retry for rejected native material requests.
    for (var attempt = 0; attempt < 20; attempt++) {
      if (_disposed) return;
      try {
        _supported = await _platform.isSupported();
        if (_disposed) return;
        notifyListeners();
        if (_supported) unawaited(_drive());
        return;
      } on MissingPluginException {
        await Future<void>.delayed(const Duration(milliseconds: 75));
      } on PlatformException {
        return;
      }
    }
  }

  Future<void> setEnabled(bool enabled) {
    _enabled = enabled;
    notifyListeners();
    if (_nativeActive && !_nativeChanging) {
      if (enabled) {
        _animation.forward();
      } else {
        _animation.reverse();
      }
    }
    return _drive();
  }

  Future<void> setDark(bool dark) {
    if (_dark == dark) return _work ?? Future<void>.value();
    _dark = dark;
    // Wake the worker to apply the new tint without resetting reveal progress.
    _animation.stop();
    return _drive();
  }

  void setReducedMotion(bool reduced) {
    final duration = reduced
        ? Duration.zero
        : AppMotionTokens.desktopMaterial.duration;
    if (_animation.duration == duration) return;
    _animation.duration = duration;
    if (_animation.isAnimating) {
      _animation.stop();
      unawaited(_drive());
    }
  }

  Future<void> _drive() {
    if (_disposed || !_supported) return Future<void>.value();
    final running = _work;
    if (running != null) return running;
    final completed = Completer<void>();
    _work = completed.future;
    unawaited(() async {
      try {
        await _settle();
        completed.complete();
      } catch (error, stack) {
        completed.completeError(error, stack);
      } finally {
        _work = null;
      }
    }());
    return completed.future;
  }

  Future<void> _settle() async {
    while (!_disposed) {
      if (_enabled) {
        if (!_nativeRequested || _appliedDark != _dark) {
          final dark = _dark;
          _reportedActive = null;
          final accepted = await _requestNative(true, dark: dark);
          if (_disposed) return;
          _nativeRequested = accepted;
          _nativeActive = accepted && (_reportedActive ?? true);
          _appliedDark = dark;
          notifyListeners();
          if (!accepted) {
            _animation.value = 0;
            return;
          }
        }
        if (!_enabled || _appliedDark != _dark) continue;
        // A composition/focus notification can make a requested brush inactive.
        // Its next native notification owns recovery; do not repeatedly re-arm.
        if (!_nativeActive) return;
        try {
          await _animation.forward().orCancel;
        } on TickerCanceled {
          continue;
        }
        if (_enabled && _appliedDark == _dark) return;
      } else {
        try {
          await _animation.reverse().orCancel;
        } on TickerCanceled {
          continue;
        }
        if (_enabled) continue;
        if (_nativeRequested) {
          final released = await _requestNative(false, dark: _dark);
          if (_disposed) return;
          if (!released) return;
          _nativeRequested = false;
          _nativeActive = false;
          notifyListeners();
        }
        if (!_enabled) return;
      }
    }
  }

  Future<bool> _requestNative(bool enabled, {required bool dark}) async {
    _nativeChanging = true;
    try {
      return await _platform.setEnabled(enabled, dark: dark);
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } finally {
      _nativeChanging = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_activeSubscription?.cancel());
    progress.dispose();
    _animation.dispose();
    super.dispose();
  }
}
