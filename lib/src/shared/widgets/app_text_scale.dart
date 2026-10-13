import 'package:flutter/material.dart';

/// Applies an app-level text scale on top of the platform text scale.
///
/// The incoming system scaler is preserved exactly, including its non-linear
/// curve, and the app [scale] is multiplied on top of it. A [scale] of `1`
/// keeps the system scaler untouched, so the default changes nothing.
///
/// Wrap the application root once so the scale reaches the whole tree:
///
/// ```dart
/// MaterialApp(
///   builder: (BuildContext context, Widget? child) => AppTextScale(
///     scale: settings.textScale,
///     child: child ?? const SizedBox.shrink(),
///   ),
///   home: const HomePage(),
/// );
/// ```
///
/// Nesting is safe. An inner [AppTextScale] reads the system scaler the outer
/// widget recorded and composes its own [scale] with that base, so an outer
/// app scale is never applied twice.
class AppTextScale extends StatefulWidget {
  const AppTextScale({super.key, this.scale = 1, required this.child})
    : assert(scale > 0, 'AppTextScale.scale must be greater than zero.');

  /// The application text scale multiplied on top of the system text scale.
  ///
  /// Must be greater than zero. The default, `1`, leaves the system scaler
  /// untouched.
  final double scale;

  /// The subtree that is scaled.
  final Widget child;

  /// Composes [appScale] onto [system] while keeping the system scaler curve.
  ///
  /// When [appScale] is `1` the system scaler is returned unchanged. When
  /// [system] is already an [_AppTextScaler], its recorded system scaler is
  /// used as the base, so nested widgets do not multiply the same app scale
  /// twice.
  static TextScaler resolveScaler(TextScaler system, double appScale) {
    assert(appScale > 0);
    final TextScaler originalSystem = system is _AppTextScaler
        ? system.systemScaler
        : system;
    if (appScale == 1) {
      return originalSystem;
    }
    return _AppTextScaler(systemScaler: originalSystem, appScale: appScale);
  }

  @override
  State<AppTextScale> createState() => _AppTextScaleState();
}

class _AppTextScaleState extends State<AppTextScale> {
  TextScaler? _system;
  double? _appScale;
  TextScaler _resolved = TextScaler.noScaling;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final incoming = media.textScaler;
    final system = incoming is _AppTextScaler
        ? incoming.systemScaler
        : incoming;
    // Retain the scaler across unrelated shell/material animation frames.
    if (_system != system || _appScale != widget.scale) {
      _system = system;
      _appScale = widget.scale;
      _resolved = AppTextScale.resolveScaler(system, widget.scale);
    }
    return MediaQuery(
      data: media.copyWith(textScaler: _resolved),
      child: widget.child,
    );
  }
}

/// A [TextScaler] that keeps the platform scaler curve and adds an app scale.
@immutable
class _AppTextScaler extends TextScaler {
  const _AppTextScaler({required this.systemScaler, required this.appScale});

  /// The system scaler this app scale is composed onto.
  final TextScaler systemScaler;

  /// The application scale multiplied on top of the system scale.
  final double appScale;

  @override
  double scale(double fontSize) => systemScaler.scale(fontSize) * appScale;

  @override
  // Required by Flutter's TextScaler interface; actual layout uses scale().
  double get textScaleFactor => scale(14) / 14;
}
