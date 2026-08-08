import 'package:flutter/material.dart';

/// Google Play reference-video calibration supplied on 2026-08-08.
///
/// The reference uses stationary page geometry. The previous route visibly
/// fades away before the incoming route becomes dominant; the incoming content
/// then fades in progressively instead of appearing in the first few frames.
const appIndependentPageOutgoingFadeCompletion = 0.45;
const appIndependentPageIncomingFadeStart = 0.55;
const appIndependentPageIncomingFadeCompletion = 1.0;
const appIndependentPagePopForegroundFadeCompletion = 0.50;
const appIndependentPagePopBackgroundFadeStart = 0.25;
const appIndependentPageTransitionDuration = Duration(milliseconds: 176);
const appIndependentPageReverseTransitionDuration = Duration(milliseconds: 128);

/// Independent-page fade-through transition.
///
/// The entering page owns only its own fade. The route below is animated via
/// [delegatedTransition], which is important for a visibly real fade-through:
/// the old route is actually dimmed instead of merely placing a transparent new
/// route above an unchanged old page. Geometry remains stationary in both
/// directions; there is no horizontal slide or scale.
class AppIndependentPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppIndependentPageTransitionsBuilder();

  @override
  Duration get transitionDuration => appIndependentPageTransitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      appIndependentPageReverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        bool allowSnapshotting,
        Widget? child,
      ) {
        if (child == null ||
            (MediaQuery.maybeOf(context)?.disableAnimations ?? false)) {
          return child;
        }
        final oldPageFade = CurvedAnimation(
          parent: secondaryAnimation,
          curve: const Interval(
            0,
            appIndependentPageOutgoingFadeCompletion,
            curve: Curves.linear,
          ),
          reverseCurve: const Interval(
            0,
            1 - appIndependentPagePopBackgroundFadeStart,
            curve: Curves.easeInQuad,
          ),
        );
        return FadeTransition(
          key: const ValueKey('independent-page-old-fade'),
          opacity: ReverseAnimation(oldPageFade),
          child: child,
        );
      };

  Widget buildIncomingTransition(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }
    final incomingFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(
        appIndependentPageIncomingFadeStart,
        appIndependentPageIncomingFadeCompletion,
        // Keep the incoming fade visible across the whole reference window;
        // the previous easeOut curve reached near-opaque in only a few frames.
        curve: Curves.linear,
      ),
      reverseCurve: const Interval(
        appIndependentPagePopForegroundFadeCompletion,
        1,
        curve: Curves.linear,
      ),
    );
    return FadeTransition(
      key: const ValueKey('independent-page-incoming-fade'),
      opacity: incomingFade,
      child: child,
    );
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return buildIncomingTransition(context, animation, child);
  }
}

/// PageRouteBuilder variant that carries the same delegated fade-through to the
/// route below. Use this when a page needs a custom transitionsBuilder (for
/// example a master-detail orientation morph) but must still participate in the
/// shared independent-page transition contract.
class AppIndependentPageRoute<T> extends PageRouteBuilder<T> {
  AppIndependentPageRoute({
    super.settings,
    super.requestFocus,
    required super.pageBuilder,
    RouteTransitionsBuilder? transitionsBuilder,
    super.transitionDuration = appIndependentPageTransitionDuration,
    super.reverseTransitionDuration =
        appIndependentPageReverseTransitionDuration,
    super.opaque = true,
    super.barrierDismissible = false,
    super.barrierColor,
    super.barrierLabel,
    super.maintainState = true,
    super.fullscreenDialog,
    super.allowSnapshotting = true,
  }) : super(
         transitionsBuilder:
             transitionsBuilder ??
             (context, animation, secondaryAnimation, child) =>
                 const AppIndependentPageTransitionsBuilder()
                     .buildIncomingTransition(context, animation, child),
       );

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      const AppIndependentPageTransitionsBuilder().delegatedTransition;
}
