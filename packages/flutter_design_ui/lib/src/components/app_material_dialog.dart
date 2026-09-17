import 'package:flutter/material.dart';

const appMaterialDialogEnterDuration = Duration(milliseconds: 400);
const appMaterialDialogExitDuration = Duration(milliseconds: 150);
const appMaterialDialogBeginScale = 0.80;
const appMaterialDialogEnterCurve = Cubic(0.1, 0.7, 0.1, 1);
const appMaterialDialogExitCurve = Cubic(0.3, 0, 0.8, 0.2);

Future<T?> showAppMaterialDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(
    AppMaterialDialogRoute<T>(
      context: context,
      builder: builder,
      themes: themes,
      barrierDismissible: barrierDismissible,
      reduceMotion: MediaQuery.maybeOf(context)?.disableAnimations ?? false,
    ),
  );
}

class AppMaterialDialogRoute<T> extends DialogRoute<T> {
  AppMaterialDialogRoute({
    required super.context,
    required super.builder,
    required this.reduceMotion,
    super.themes,
    super.barrierDismissible = true,
  }) : super(
          traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
          animationStyle: const AnimationStyle(
            duration: appMaterialDialogEnterDuration,
            reverseDuration: appMaterialDialogExitDuration,
          ),
        );

  final bool reduceMotion;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : appMaterialDialogEnterDuration;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : appMaterialDialogExitDuration;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion) return child;
    return FadeTransition(
      opacity: _AppMaterialDialogOpacityAnimation(animation),
      child: ScaleTransition(
        scale: _AppMaterialDialogScaleAnimation(animation),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

class _AppMaterialDialogScaleAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _AppMaterialDialogScaleAnimation(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value {
    if (parent.status == AnimationStatus.reverse) return 1;
    final progress = appMaterialDialogEnterCurve.transform(parent.value);
    return appMaterialDialogBeginScale +
        (1 - appMaterialDialogBeginScale) * progress;
  }
}

class _AppMaterialDialogOpacityAnimation extends Animation<double>
    with AnimationWithParentMixin<double> {
  _AppMaterialDialogOpacityAnimation(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value {
    if (parent.status == AnimationStatus.reverse) {
      final exitProgress = 1 - parent.value;
      return 1 - appMaterialDialogExitCurve.transform(exitProgress);
    }
    return appMaterialDialogEnterCurve.transform(parent.value);
  }
}
