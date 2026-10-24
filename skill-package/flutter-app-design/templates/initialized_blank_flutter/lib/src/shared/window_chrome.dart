import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_ui_tokens.dart';
import 'widgets/app_acrylic_material.dart';

abstract final class WindowsChromeContract {
  static const chromeChannel = 'app/windows_chrome';
  static const captionVisualChannel = 'app/windows_caption_visuals';
}

class WindowChrome extends StatefulWidget {
  const WindowChrome({
    super.key,
    required this.child,
    required this.title,
    this.nativeMaterialVisible = false,
    this.materialAnimation,
  });

  final Widget child;
  final String title;

  /// True once the native DWM material is confirmed active. Only then may the
  /// root fill be cleared: clearing it before the platform material is armed
  /// would expose an unblurred transparent hole instead of a backdrop.
  final bool nativeMaterialVisible;
  final Animation<double>? materialAnimation;

  @override
  State<WindowChrome> createState() => _WindowChromeState();
}

class _WindowChromeState extends State<WindowChrome> {
  static const _chromeChannel = MethodChannel(
    WindowsChromeContract.chromeChannel,
  );
  static const _channel = MethodChannel(
    WindowsChromeContract.captionVisualChannel,
  );
  static bool _chromeInitialized = false;

  int _hoveredButton = 0;
  int _pressedButton = 0;
  bool _maximized = false;

  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    if (_isWindows) {
      unawaited(_initializeWindowsChrome());
    }
  }

  Future<void> _initializeWindowsChrome() async {
    await _ensureWindowsChrome();
    if (!mounted || !_isWindows) return;
    _channel.setMethodCallHandler(_handleCaptionVisualUpdate);
  }

  static Future<void> _ensureWindowsChrome() {
    if (_chromeInitialized) return Future<void>.value();
    return _chromeChannel
        .invokeMethod<bool>('initialize')
        .then(
          (_) {
            _chromeInitialized = true;
          },
          onError: (Object error, StackTrace stack) {
            if (error is MissingPluginException || error is PlatformException) {
              return;
            }
            Error.throwWithStackTrace(error, stack);
          },
        );
  }

  @override
  void dispose() {
    if (_isWindows) {
      _channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  Future<void> _handleCaptionVisualUpdate(MethodCall call) async {
    if (call.method != 'update' || call.arguments is! Map) return;
    final arguments = call.arguments as Map;
    final hovered = arguments['hovered'];
    final pressed = arguments['pressed'];
    final maximized = arguments['maximized'];
    if (hovered is! int || pressed is! int || maximized is! bool || !mounted) {
      return;
    }
    setState(() {
      _hoveredButton = hovered;
      _pressedButton = pressed;
      _maximized = maximized;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isWindows) return widget.child;

    // Pane backgrounds fill the entire window. Headers and controls consume
    // the caption inset inside their surfaces; the caption only overlays them.
    final mediaQuery = MediaQuery.of(context);
    final contentMediaQuery = mediaQuery.copyWith(
      padding: EdgeInsets.fromLTRB(
        mediaQuery.padding.left,
        AppUiTokens.windowsTitleBarHeight,
        mediaQuery.padding.right,
        mediaQuery.padding.bottom,
      ),
      viewPadding: EdgeInsets.fromLTRB(
        mediaQuery.viewPadding.left,
        AppUiTokens.windowsTitleBarHeight,
        mediaQuery.viewPadding.right,
        mediaQuery.viewPadding.bottom,
      ),
    );

    // The window root must not leave the embedder's fallback fill in place.
    // That fill is opaque, and it sits between the native DWM material and
    // everything Flutter paints -- which is what turned the material into a
    // fixed, unchanging backdrop. Clearing it here makes the material the
    // bottom-most visible layer, with the title bar inheriting it in place.
    //
    // This is also where the material state becomes available to the whole
    // subtree: every layer that may paint nothing reads [AppAcrylicMaterial]
    // instead of re-deriving the answer from theme alpha, so no layer can go
    // transparent while the platform material is not actually armed.
    // The window-level fallback has to be a real opaque surface: this widget is
    // mounted above the embedder fill, so the only state that may show the bare
    // desktop is the one where the platform confirmed the material. Reading the
    // scaffold colour here instead would pick up the transparent-window scaffold
    // and leave the window unpainted whenever the material is not live.
    final opaqueWindowFill = Theme.of(context).colorScheme.surface;

    return AppAcrylicMaterial(
      visible: widget.nativeMaterialVisible,
      progress: widget.materialAnimation,
      child: AppAcrylicSurface(
        key: const ValueKey('app-window-acrylic-background'),
        opaqueColor: opaqueWindowFill,
        child: Stack(
          fit: StackFit.expand,
          children: [
            MediaQuery(
              key: const ValueKey('app-window-content-viewport'),
              data: contentMediaQuery,
              child: widget.child,
            ),
            Align(
              alignment: Alignment.topCenter,
              child: _WindowsTitleBar(
                title: widget.title,
                hoveredButton: _hoveredButton,
                pressedButton: _pressedButton,
                maximized: _maximized,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WindowsTitleBar extends StatelessWidget {
  const _WindowsTitleBar({
    required this.title,
    required this.hoveredButton,
    required this.pressedButton,
    required this.maximized,
  });

  final String title;
  final int hoveredButton;
  final int pressedButton;
  final bool maximized;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$title 窗口标题栏',
      child: IgnorePointer(
        child: Container(
          key: const ValueKey('windows-custom-titlebar'),
          height: AppUiTokens.windowsTitleBarHeight,
          color: Colors.transparent,
          child: Align(
            alignment: Alignment.topRight,
            child: _CaptionButtonVisuals(
              hoveredButton: hoveredButton,
              pressedButton: pressedButton,
              maximized: maximized,
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptionButtonVisuals extends StatelessWidget {
  const _CaptionButtonVisuals({
    required this.hoveredButton,
    required this.pressedButton,
    required this.maximized,
  });

  final int hoveredButton;
  final int pressedButton;
  final bool maximized;

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const ValueKey('windows-caption-visuals'),
      mainAxisSize: MainAxisSize.min,
      children: [
        _CaptionButtonVisual(
          buttonId: 1,
          glyph: _CaptionGlyphKind.minimize,
          semanticLabel: '最小化',
          hoveredButton: hoveredButton,
          pressedButton: pressedButton,
        ),
        _CaptionButtonVisual(
          buttonId: 2,
          glyph: maximized
              ? _CaptionGlyphKind.restore
              : _CaptionGlyphKind.maximize,
          semanticLabel: maximized ? '还原' : '最大化',
          hoveredButton: hoveredButton,
          pressedButton: pressedButton,
        ),
        _CaptionButtonVisual(
          buttonId: 3,
          glyph: _CaptionGlyphKind.close,
          semanticLabel: '关闭',
          hoveredButton: hoveredButton,
          pressedButton: pressedButton,
          danger: true,
        ),
      ],
    );
  }
}

class _CaptionButtonVisual extends StatelessWidget {
  const _CaptionButtonVisual({
    required this.buttonId,
    required this.glyph,
    required this.semanticLabel,
    required this.hoveredButton,
    required this.pressedButton,
    this.danger = false,
  });

  final int buttonId;
  final _CaptionGlyphKind glyph;
  final String semanticLabel;
  final int hoveredButton;
  final int pressedButton;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hovered = hoveredButton == buttonId;
    final pressed = pressedButton == buttonId;
    final background = pressed
        ? danger
              ? const Color(0xFFC50F1F)
              : scheme.onSurface.withValues(alpha: .12)
        : hovered
        ? danger
              ? const Color(0xFFE81123)
              : scheme.onSurface.withValues(alpha: .08)
        : Colors.transparent;
    final foreground = danger && (hovered || pressed)
        ? Colors.white
        : scheme.onSurfaceVariant;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      label: semanticLabel,
      child: AnimatedContainer(
        key: ValueKey('windows-caption-button-$buttonId'),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        width: AppUiTokens.windowsCaptionButtonWidth,
        height: AppUiTokens.windowsTitleBarHeight,
        color: background,
        alignment: Alignment.center,
        child: CustomPaint(
          key: ValueKey('windows-caption-glyph-$buttonId'),
          size: const Size.square(10),
          painter: _CaptionGlyphPainter(glyph: glyph, color: foreground),
        ),
      ),
    );
  }
}

enum _CaptionGlyphKind { minimize, maximize, restore, close }

class _CaptionGlyphPainter extends CustomPainter {
  const _CaptionGlyphPainter({required this.glyph, required this.color});

  final _CaptionGlyphKind glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter
      ..isAntiAlias = true;

    switch (glyph) {
      case _CaptionGlyphKind.minimize:
        canvas.drawLine(const Offset(1, 5), const Offset(9, 5), paint);
      case _CaptionGlyphKind.maximize:
        canvas.drawRect(const Rect.fromLTWH(1, 1, 8, 8), paint);
      case _CaptionGlyphKind.restore:
        canvas.drawPath(
          Path()
            ..moveTo(3, 1)
            ..lineTo(9, 1)
            ..lineTo(9, 7),
          paint,
        );
        canvas.drawRect(const Rect.fromLTWH(1, 3, 6, 6), paint);
      case _CaptionGlyphKind.close:
        canvas.drawLine(const Offset(1, 1), const Offset(9, 9), paint);
        canvas.drawLine(const Offset(9, 1), const Offset(1, 9), paint);
    }
  }

  @override
  bool shouldRepaint(_CaptionGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}
