import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// WinIsland-compatible message geometry and timing.
///
/// The behavior is independently implemented from the public WinIsland motion
/// contract. No upstream GPL source is vendored into this project.
abstract final class AppDynamicIslandMessageMotion {
  static const double compactWidth = 120;
  static const double compactHeight = 27;
  static const double notificationWidth = 330;
  static const double notificationHeight = 82;
  static const double topOffset = 10;
  static const double canvasPadding = 80;
  static const double notificationEnterOffset = 7;

  static const Duration displayDuration = Duration(seconds: 5);
  static const Duration contentEnterDuration = Duration(milliseconds: 220);
  static const Duration contentExitDuration = Duration(milliseconds: 280);

  static const double springStiffness = .10;
  static const double springDamping = .68;
  static const double reverseMomentumRetention = .35;
  static const double retargetVelocityDistanceRatio = .20;

  static const Size previewCanvasSize = Size(
    notificationWidth + canvasPadding,
    notificationHeight + canvasPadding,
  );
}

@immutable
class AppDynamicIslandMessageData {
  const AppDynamicIslandMessageData({
    required this.title,
    required this.message,
    this.appName = 'Luma UI Lab',
    this.duration = AppDynamicIslandMessageMotion.displayDuration,
    this.icon = Icons.notifications_rounded,
  });

  final String appName;
  final String title;
  final String message;
  final Duration duration;
  final IconData icon;
}

class AppDynamicIslandMessageController extends ChangeNotifier {
  AppDynamicIslandMessageData? get message => _message;
  AppDynamicIslandMessageData? _message;

  bool get isShowing => _message != null;

  void show(AppDynamicIslandMessageData message) {
    _message = message;
    notifyListeners();
  }

  void dismiss() {
    if (_message == null) return;
    _message = null;
    notifyListeners();
  }
}

/// In-app rendering of the external Dynamic Island message control.
///
/// The surface morphs using the same width/height/radius spring model as the
/// external Windows/Android overlay. Text is never scaled with the surface:
/// notification content is always laid out at its final 330x82 extent and is
/// revealed by clipping + opacity + a 7dp ease-out translation.
class AppDynamicIslandMessage extends StatefulWidget {
  const AppDynamicIslandMessage({
    super.key,
    required this.controller,
    this.retainCompactWhenIdle = true,
    this.onTap,
  });

  final AppDynamicIslandMessageController controller;
  final bool retainCompactWhenIdle;
  final VoidCallback? onTap;

  @override
  State<AppDynamicIslandMessage> createState() =>
      _AppDynamicIslandMessageState();
}

class _AppDynamicIslandMessageState extends State<AppDynamicIslandMessage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  final Stopwatch _clock = Stopwatch()..start();
  late final _WinIslandSpring _width = _WinIslandSpring(
    AppDynamicIslandMessageMotion.compactWidth,
  );
  late final _WinIslandSpring _height = _WinIslandSpring(
    AppDynamicIslandMessageMotion.compactHeight,
  );
  late final _WinIslandSpring _radius = _WinIslandSpring(
    AppDynamicIslandMessageMotion.compactHeight / 2,
  );

  AppDynamicIslandMessageData? _currentMessage;
  Timer? _autoDismissTimer;
  int _lastFrameMicros = 0;
  int? _contentEnterStartedMicros;
  int? _contentExitStartedMicros;
  bool _surfaceVisible = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    _surfaceVisible = widget.retainCompactWhenIdle;
    if (widget.controller.message != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleControllerChanged();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _snapToTargets();
    }
  }

  @override
  void didUpdateWidget(covariant AppDynamicIslandMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
      _handleControllerChanged();
    }
    if (oldWidget.retainCompactWhenIdle != widget.retainCompactWhenIdle &&
        widget.controller.message == null) {
      setState(() => _surfaceVisible = widget.retainCompactWhenIdle);
    }
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    widget.controller.removeListener(_handleControllerChanged);
    _ticker.dispose();
    _clock.stop();
    super.dispose();
  }

  void _handleControllerChanged() {
    final next = widget.controller.message;
    if (next != null) {
      _autoDismissTimer?.cancel();
      _currentMessage = next;
      _surfaceVisible = true;
      _contentEnterStartedMicros = _clock.elapsedMicroseconds;
      _contentExitStartedMicros = null;
      _retarget(
        width: AppDynamicIslandMessageMotion.notificationWidth,
        height: AppDynamicIslandMessageMotion.notificationHeight,
      );
      _autoDismissTimer = Timer(next.duration, widget.controller.dismiss);
      _startTicker();
      if (mounted) setState(() {});
      return;
    }

    if (_currentMessage == null) return;
    _autoDismissTimer?.cancel();
    _contentExitStartedMicros ??= _clock.elapsedMicroseconds;
    _retarget(
      width: AppDynamicIslandMessageMotion.compactWidth,
      height: AppDynamicIslandMessageMotion.compactHeight,
    );
    _startTicker();
    if (mounted) setState(() {});
  }

  void _retarget({required double width, required double height}) {
    _width.retarget(width);
    _height.retarget(height);
    _radius.retarget(height / 2);
    if (_reduceMotion) _snapToTargets();
  }

  void _snapToTargets() {
    _width.snap();
    _height.snap();
    _radius.snap();
  }

  void _startTicker() {
    _lastFrameMicros = _clock.elapsedMicroseconds;
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final now = _clock.elapsedMicroseconds;
    final deltaSeconds = math.max(0, now - _lastFrameMicros) / 1000000.0;
    _lastFrameMicros = now;
    if (_reduceMotion) {
      _snapToTargets();
    } else {
      final normalizedDt = (deltaSeconds * 60).clamp(.1, 6.0).toDouble();
      _width.tick(normalizedDt);
      _height.tick(normalizedDt);
      _radius.tick(normalizedDt);
    }

    final controllerHasMessage = widget.controller.message != null;
    final enterFinished = _contentEnterProgress(now) >= 1;
    final exitFinished = _contentExitProgress(now) <= 0;
    final geometrySettled =
        _width.isSettled && _height.isSettled && _radius.isSettled;

    if (!controllerHasMessage && exitFinished && geometrySettled) {
      _currentMessage = null;
      _contentEnterStartedMicros = null;
      _contentExitStartedMicros = null;
      _surfaceVisible = widget.retainCompactWhenIdle;
      _ticker.stop();
    } else if (controllerHasMessage && enterFinished && geometrySettled) {
      _ticker.stop();
    }

    if (mounted) setState(() {});
  }

  double _contentEnterProgress([int? nowMicros]) {
    final start = _contentEnterStartedMicros;
    if (start == null) return 0;
    if (_reduceMotion) return 1;
    final elapsedMicros = (nowMicros ?? _clock.elapsedMicroseconds) - start;
    final linear =
        (elapsedMicros /
                AppDynamicIslandMessageMotion
                    .contentEnterDuration
                    .inMicroseconds)
            .clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(linear.toDouble());
  }

  double _contentExitProgress([int? nowMicros]) {
    final start = _contentExitStartedMicros;
    if (start == null) return 1;
    if (_reduceMotion) return 0;
    final elapsedMicros = (nowMicros ?? _clock.elapsedMicroseconds) - start;
    return (1 -
            elapsedMicros /
                AppDynamicIslandMessageMotion
                    .contentExitDuration
                    .inMicroseconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final canvasSize = AppDynamicIslandMessageMotion.previewCanvasSize;
    if (!_surfaceVisible && _currentMessage == null) {
      return SizedBox.fromSize(size: canvasSize);
    }

    final width = _width.value.clamp(
      AppDynamicIslandMessageMotion.compactWidth,
      AppDynamicIslandMessageMotion.notificationWidth + 18,
    );
    final height = _height.value.clamp(
      AppDynamicIslandMessageMotion.compactHeight,
      AppDynamicIslandMessageMotion.notificationHeight + 10,
    );
    final radius = _radius.value.clamp(0.0, height / 2);
    final enter = _contentEnterProgress();
    final exit = _contentExitProgress();
    final opacity = enter * exit;
    final message = _currentMessage;

    return SizedBox.fromSize(
      size: canvasSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: (canvasSize.width - width) / 2,
            top: AppDynamicIslandMessageMotion.topOffset,
            width: width,
            height: height,
            child: Semantics(
              liveRegion: message != null,
              button: widget.onTap != null,
              label: message == null
                  ? '灵动岛消息'
                  : '${message.appName}，${message.title}，${message.message}',
              child: Material(
                key: const ValueKey('app-dynamic-island-surface'),
                color: Colors.black,
                shadowColor: Colors.black.withValues(alpha: .42),
                elevation: 12,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(radius),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onTap,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (message != null)
                        Align(
                          alignment: Alignment.topCenter,
                          child: OverflowBox(
                            alignment: Alignment.topCenter,
                            minWidth:
                                AppDynamicIslandMessageMotion.notificationWidth,
                            maxWidth:
                                AppDynamicIslandMessageMotion.notificationWidth,
                            minHeight: AppDynamicIslandMessageMotion
                                .notificationHeight,
                            maxHeight: AppDynamicIslandMessageMotion
                                .notificationHeight,
                            child: SizedBox(
                              width: AppDynamicIslandMessageMotion
                                  .notificationWidth,
                              height: AppDynamicIslandMessageMotion
                                  .notificationHeight,
                              child: Opacity(
                                key: const ValueKey(
                                  'app-dynamic-island-message-content',
                                ),
                                opacity: opacity.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(
                                    0,
                                    (1 - enter) *
                                        AppDynamicIslandMessageMotion
                                            .notificationEnterOffset,
                                  ),
                                  child: _DynamicIslandMessageContent(
                                    data: message,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DynamicIslandMessageContent extends StatelessWidget {
  const _DynamicIslandMessageContent({required this.data});

  final AppDynamicIslandMessageData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox.square(
            dimension: 42,
            child: Material(
              color: Colors.white.withValues(alpha: .12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
              clipBehavior: Clip.antiAlias,
              child: Icon(data.icon, size: 24, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.appName,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(
                    color: Color(0xA6FFFFFF),
                    fontSize: 11,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.title,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.message,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.fade,
                  style: const TextStyle(
                    color: Color(0xB8FFFFFF),
                    fontSize: 11,
                    height: 1.08,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WinIslandSpring {
  _WinIslandSpring(double initial) : value = initial, target = initial;

  double value;
  double velocity = 0;
  double target;

  void retarget(double nextTarget) {
    if ((target - nextTarget).abs() <= double.minPositive) return;
    target = nextTarget;
    final distance = target - value;
    if (distance.abs() <= .000001) {
      velocity = 0;
      value = target;
      return;
    }
    final speed = velocity * distance < 0
        ? velocity.abs() *
              AppDynamicIslandMessageMotion.reverseMomentumRetention
        : velocity.abs();
    velocity = math
        .min(
          speed,
          distance.abs() *
              AppDynamicIslandMessageMotion.retargetVelocityDistanceRatio,
        )
        .copysign(distance);
  }

  void tick(double normalizedDt) {
    final force =
        (target - value) *
        AppDynamicIslandMessageMotion.springStiffness *
        normalizedDt;
    velocity =
        (velocity + force) *
        math
            .pow(AppDynamicIslandMessageMotion.springDamping, normalizedDt)
            .toDouble();
    value += velocity * normalizedDt;
    if (!value.isFinite || !velocity.isFinite) {
      value = target;
      velocity = 0;
      return;
    }
    if (isSettled) snap();
  }

  bool get isSettled => (target - value).abs() <= .04 && velocity.abs() <= .004;

  void snap() {
    value = target;
    velocity = 0;
  }
}

extension on double {
  double copysign(double signSource) => signSource.isNegative ? -abs() : abs();
}
