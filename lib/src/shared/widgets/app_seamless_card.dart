import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

const appSeamlessCardDuration = Duration(milliseconds: 280);
const appSeamlessCardReverseDuration = Duration(milliseconds: 240);

typedef AppSeamlessCardExpandedBuilder =
    Widget Function(BuildContext context, VoidCallback dismiss);
typedef AppSeamlessCardTargetRectBuilder =
    Rect Function(BuildContext context, Rect sourceRect);

enum AppSeamlessCardPresentation { modal, card }

/// A source card that transforms into another Material surface while preserving
/// its real screen-space origin.
///
/// [AppSeamlessCardPresentation.modal] keeps the traditional blurred/scrimmed
/// detail treatment. [AppSeamlessCardPresentation.card] is a non-modal overlay:
/// the source can become another card at a caller-provided target rectangle
/// without turning the interaction into a dialog.
class AppSeamlessCard extends StatefulWidget {
  const AppSeamlessCard({
    super.key,
    required this.child,
    required this.expandedBuilder,
    this.presentation = AppSeamlessCardPresentation.modal,
    this.targetRectBuilder,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.targetBorderRadius = const BorderRadius.all(Radius.circular(30)),
    this.maxWidth = 680,
    this.maxHeight = 640,
    this.semanticLabel,
  });

  final Widget child;
  final AppSeamlessCardExpandedBuilder expandedBuilder;
  final AppSeamlessCardPresentation presentation;
  final AppSeamlessCardTargetRectBuilder? targetRectBuilder;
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
  bool _surfaceOpen = false;

  Future<void> _open() async {
    if (_surfaceOpen) return;
    setState(() => _surfaceOpen = true);
    await showAppSeamlessCard<void>(
      context,
      anchorKey: _anchorKey,
      source: widget.child,
      expandedBuilder: widget.expandedBuilder,
      presentation: widget.presentation,
      targetRectBuilder: widget.targetRectBuilder,
      sourceBorderRadius: widget.borderRadius,
      targetBorderRadius: widget.targetBorderRadius,
      maxWidth: widget.maxWidth,
      maxHeight: widget.maxHeight,
    );
    if (mounted) setState(() => _surfaceOpen = false);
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
            child: Opacity(opacity: _surfaceOpen ? 0 : 1, child: widget.child),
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
  required AppSeamlessCardExpandedBuilder expandedBuilder,
  AppSeamlessCardPresentation presentation = AppSeamlessCardPresentation.modal,
  AppSeamlessCardTargetRectBuilder? targetRectBuilder,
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

  if (presentation == AppSeamlessCardPresentation.card) {
    final overlay = Overlay.of(context);
    final completer = Completer<T?>();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _SeamlessCardOverlayEntry(
        sourceRect: sourceRect,
        source: source,
        expandedBuilder: expandedBuilder,
        targetRectBuilder: targetRectBuilder,
        sourceBorderRadius: sourceBorderRadius,
        targetBorderRadius: targetBorderRadius,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        onDismissed: () {
          entry.remove();
          if (!completer.isCompleted) completer.complete(null);
        },
      ),
    );
    overlay.insert(entry);
    return completer.future;
  }

  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final route = PageRouteBuilder<T>(
    opaque: false,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    transitionDuration: reduceMotion ? Duration.zero : appSeamlessCardDuration,
    reverseTransitionDuration: reduceMotion
        ? Duration.zero
        : appSeamlessCardReverseDuration,
    pageBuilder: (routeContext, animation, secondaryAnimation) {
      return _SeamlessCardRouteSurface(
        sourceRect: sourceRect,
        source: source,
        expandedBuilder: expandedBuilder,
        presentation: presentation,
        targetRectBuilder: targetRectBuilder,
        sourceBorderRadius: sourceBorderRadius,
        targetBorderRadius: targetBorderRadius,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        animation: animation,
        dismiss: () {
          Navigator.of(routeContext).maybePop();
        },
      );
    },
  );
  Navigator.of(context).push<T>(route);
  return route.completed;
}

class _SeamlessCardOverlayEntry extends StatefulWidget {
  const _SeamlessCardOverlayEntry({
    required this.sourceRect,
    required this.source,
    required this.expandedBuilder,
    required this.targetRectBuilder,
    required this.sourceBorderRadius,
    required this.targetBorderRadius,
    required this.maxWidth,
    required this.maxHeight,
    required this.onDismissed,
  });

  final Rect sourceRect;
  final Widget source;
  final AppSeamlessCardExpandedBuilder expandedBuilder;
  final AppSeamlessCardTargetRectBuilder? targetRectBuilder;
  final BorderRadius sourceBorderRadius;
  final BorderRadius targetBorderRadius;
  final double maxWidth;
  final double maxHeight;
  final VoidCallback onDismissed;

  @override
  State<_SeamlessCardOverlayEntry> createState() =>
      _SeamlessCardOverlayEntryState();
}

class _SeamlessCardOverlayEntryState extends State<_SeamlessCardOverlayEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: appSeamlessCardDuration,
    reverseDuration: appSeamlessCardReverseDuration,
  );
  bool _started = false;
  bool _dismissing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 1;
    } else {
      _animation.forward();
    }
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 0;
    } else {
      await _animation.reverse();
    }
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SeamlessCardRouteSurface(
      sourceRect: widget.sourceRect,
      source: widget.source,
      expandedBuilder: widget.expandedBuilder,
      presentation: AppSeamlessCardPresentation.card,
      targetRectBuilder: widget.targetRectBuilder,
      sourceBorderRadius: widget.sourceBorderRadius,
      targetBorderRadius: widget.targetBorderRadius,
      maxWidth: widget.maxWidth,
      maxHeight: widget.maxHeight,
      animation: _animation,
      dismiss: _dismiss,
    );
  }
}

class _SeamlessCardRouteSurface extends StatelessWidget {
  const _SeamlessCardRouteSurface({
    required this.sourceRect,
    required this.source,
    required this.expandedBuilder,
    required this.presentation,
    required this.targetRectBuilder,
    required this.sourceBorderRadius,
    required this.targetBorderRadius,
    required this.maxWidth,
    required this.maxHeight,
    required this.animation,
    required this.dismiss,
  });

  final Rect sourceRect;
  final Widget source;
  final AppSeamlessCardExpandedBuilder expandedBuilder;
  final AppSeamlessCardPresentation presentation;
  final AppSeamlessCardTargetRectBuilder? targetRectBuilder;
  final BorderRadius sourceBorderRadius;
  final BorderRadius targetBorderRadius;
  final double maxWidth;
  final double maxHeight;
  final Animation<double> animation;
  final VoidCallback dismiss;

  Rect _defaultTargetRect(BuildContext context) {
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

  Rect _targetRect(BuildContext context) {
    return targetRectBuilder?.call(context, sourceRect) ??
        _defaultTargetRect(context);
  }

  Widget _fixedExtent({required Size size, required Widget child}) {
    return OverflowBox(
      alignment: Alignment.topLeft,
      minWidth: size.width,
      maxWidth: size.width,
      minHeight: size.height,
      maxHeight: size.height,
      child: SizedBox.fromSize(size: size, child: child),
    );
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
      curve: const Interval(.08, .55, curve: Curves.easeOutCubic),
    );
    final detailFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(.42, .92, curve: Curves.easeOutCubic),
    );
    final isModal = presentation == AppSeamlessCardPresentation.modal;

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
          final blur = isModal ? 8 * t : 0.0;
          final detailOpacity = detailFade.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (isModal)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: dismiss,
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
                            ignoring: animation.value > .48,
                            child: Opacity(
                              opacity: 1 - sourceFade.value,
                              child: _fixedExtent(
                                size: sourceRect.size,
                                child: source,
                              ),
                            ),
                          ),
                          IgnorePointer(
                            ignoring: animation.value < .78,
                            child: Opacity(
                              key: const ValueKey('app-seamless-card-expanded'),
                              opacity: detailOpacity,
                              child: Transform.translate(
                                offset: Offset(0, 8 * (1 - detailOpacity)),
                                child: _fixedExtent(
                                  size: target.size,
                                  child: expandedBuilder(context, dismiss),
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
          );
        },
      ),
    );
  }
}
