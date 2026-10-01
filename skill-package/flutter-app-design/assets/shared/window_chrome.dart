import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_ui_tokens.dart';

abstract final class WindowsChromeContract {
  static const captionVisualChannel = 'app/windows_caption_visuals';
}

class WindowChrome extends StatefulWidget {
  const WindowChrome({super.key, required this.child, required this.title});

  final Widget child;
  final String title;

  @override
  State<WindowChrome> createState() => _WindowChromeState();
}

class _WindowChromeState extends State<WindowChrome> {
  static const _channel = MethodChannel(
    WindowsChromeContract.captionVisualChannel,
  );

  int _hoveredButton = 0;
  int _pressedButton = 0;
  bool _maximized = false;

  bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  @override
  void initState() {
    super.initState();
    if (_isWindows) {
      _channel.setMethodCallHandler(_handleCaptionVisualUpdate);
    }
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

    // The title bar is a transparent overlay, not a reserved band. Content is
    // laid out full-bleed behind it so the root background layer stays
    // continuous from the window's top edge down -- reserving a strip here
    // exposed a second, lighter layer across the top 32dp and made the title
    // bar read as its own surface. The caption-button cluster paints over the
    // top-right corner inside the overlay itself, so no content inset is needed
    // for it.
    final mediaQuery = MediaQuery.of(context);
    final contentMediaQuery = mediaQuery.copyWith(
      padding: EdgeInsets.fromLTRB(
        mediaQuery.padding.left,
        mediaQuery.padding.top,
        mediaQuery.padding.right,
        mediaQuery.padding.bottom,
      ),
      viewPadding: EdgeInsets.fromLTRB(
        mediaQuery.viewPadding.left,
        mediaQuery.viewPadding.top,
        mediaQuery.viewPadding.right,
        mediaQuery.viewPadding.bottom,
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(data: contentMediaQuery, child: widget.child),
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
