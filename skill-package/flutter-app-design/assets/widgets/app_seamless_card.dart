import 'dart:ui';

import 'package:flutter/material.dart';

const appSeamlessCardDuration = Duration(milliseconds: 280);
const appSeamlessCardReverseDuration = Duration(milliseconds: 240);

/// A source card that expands into a larger Material surface while preserving
/// its screen-space origin. The route reverses into the same source rectangle.
class AppSeamlessCard extends StatefulWidget {
  const AppSeamlessCard({
    super.key,
    required this.child,
    required this.expandedBuilder,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.targetBorderRadius = const BorderRadius.all(Radius.circular(30)),
    this.maxWidth = 680,
    this.maxHeight = 640,
    this.semanticLabel,
  });

  final Widget child;
  final WidgetBuilder expandedBuilder;
  final BorderRadius borderRadius;
  final BorderRadius targetBorderRadius;
  final double maxWidth;
  final double maxHeight;
  final String? semanticLabel;

  @override
  State<AppSeamlessCard> createState() => _AppSeamlessCardState();
}

class _AppSeamlessCardState extends State<AppSeamlessCard> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _routeOpen = false;

  Future<void> _open() async {
    if (_routeOpen) return;
    setState(() => _routeOpen = true);
    await showAppSeamlessCard<void>(
      context,
      anchorKey: _anchorKey,
      source: widget.child,
      expandedBuilder: widget.expandedBuilder,
      sourceBorderRadius: widget.borderRadius,
      targetBorderRadius: widget.targetBorderRadius,
      maxWidth: widget.maxWidth,
      maxHeight: widget.maxHeight,
    );
    if (mounted) setState(() => _routeOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: RepaintBoundary(
        key: _anchorKey,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _open,
            child: Opacity(opacity: _routeOpen ? 0 : 1, child: widget.child),
          ),
        ),
      ),
    );
  }
}

Future<T?> showAppSeamlessCard<T>(
  BuildContext context, {
  required GlobalKey anchorKey,
  required Widget source,
  required WidgetBuilder expandedBuilder,
  BorderRadius sourceBorderRadius = const BorderRadius.all(Radius.circular(24)),
  BorderRadius targetBorderRadius = const BorderRadius.all(Radius.circular(30)),
  double maxWidth = 680,
  double maxHeight = 640,
}) {
  final renderObject = anchorKey.currentContext?.findRenderObject();
  if (renderObject is! RenderBox || !renderObject.hasSize) {
    return Future<T?>.value(null);
  }
  final sourceRect =
      renderObject.localToGlobal(Offset.zero) & renderObject.size;
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: reduceMotion
          ? Duration.zero
          : appSeamlessCardDuration,
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : appSeamlessCardReverseDuration,
      pageBuilder: (routeContext, animation, secondaryAnimation) {
        return _SeamlessCardRouteSurface(
          sourceRect: sourceRect,
          source: source,
          expandedBuilder: expandedBuilder,
          sourceBorderRadius: sourceBorderRadius,
          targetBorderRadius: targetBorderRadius,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
          animation: animation,
        );
      },
    ),
  );
}

class _SeamlessCardRouteSurface extends StatelessWidget {
  const _SeamlessCardRouteSurface({
    required this.sourceRect,
    required this.source,
    required this.expandedBuilder,
    required this.sourceBorderRadius,
    required this.targetBorderRadius,
    required this.maxWidth,
    required this.maxHeight,
    required this.animation,
  });

  final Rect sourceRect;
  final Widget source;
  final WidgetBuilder expandedBuilder;
  final BorderRadius sourceBorderRadius;
  final BorderRadius targetBorderRadius;
  final double maxWidth;
  final double maxHeight;
  final Animation<double> animation;

  Rect _targetRect(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    const edge = 16.0;
    final usable = Rect.fromLTRB(
      edge,
      padding.top + edge,
      size.width - edge,
      size.height - padding.bottom - edge,
    );
    final width = usable.width.clamp(0.0, maxWidth).toDouble();
    final height = usable.height.clamp(0.0, maxHeight).toDouble();
    return Rect.fromCenter(center: usable.center, width: width, height: height);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final target = _targetRect(context);
    final rectTween = RectTween(begin: sourceRect, end: target);
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: Curves.easeInOutCubic,
    );
    final sourceFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, .42, curve: Curves.easeOut),
      reverseCurve: const Interval(.58, 1, curve: Curves.easeIn),
    );
    final detailFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(.18, .78, curve: Curves.easeOutCubic),
      reverseCurve: const Interval(.12, .72, curve: Curves.easeInCubic),
    );

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = curved.value;
          final rect = rectTween.lerp(t)!;
          final radius = BorderRadius.lerp(
            sourceBorderRadius,
            targetBorderRadius,
            t,
          )!;
          final blur = 8 * t;
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).maybePop(),
                child: BackdropFilter(
                  key: const ValueKey('app-seamless-card-backdrop'),
                  filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: ColoredBox(
                    color: scheme.scrim.withValues(alpha: .30 * t),
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: rect,
                child: RepaintBoundary(
                  child: ClipRRect(
                    borderRadius: radius,
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      key: const ValueKey('app-seamless-card-surface'),
                      color: scheme.surfaceContainerHigh,
                      elevation: 8 * t,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          IgnorePointer(
                            ignoring: animation.value > .34,
                            child: Opacity(
                              opacity: 1 - sourceFade.value,
                              child: FittedBox(
                                fit: BoxFit.fill,
                                alignment: Alignment.topLeft,
                                child: SizedBox(
                                  width: sourceRect.width,
                                  height: sourceRect.height,
                                  child: source,
                                ),
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: animation.value < .72,
                            child: Opacity(
                              key: const ValueKey('app-seamless-card-expanded'),
                              opacity: detailFade.value,
                              child: expandedBuilder(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
