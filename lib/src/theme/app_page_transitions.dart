import 'package:flutter/material.dart';

/// Google Play reference-video calibration supplied on 2026-08-08.
///
/// Frame-by-frame inspection of the ~62.6 fps recording shows a true
/// fade-through rather than a horizontal slide: the old page fades to the
/// shared surface first, then the new page fades in. In the reference push the
/// old page starts fading around frame 112, the new page begins around frame
/// 118, and the route is visually settled around frame 123: about 176ms total.
/// Pop settles in about 128ms.
const appIndependentPageOutgoingFadeCompletion = 0.45;
const appIndependentPageIncomingFadeStart = 0.55;
const appIndependentPageIncomingFadeCompletion = 1.0;
const appIndependentPagePopForegroundFadeCompletion = 0.50;
const appIndependentPagePopBackgroundFadeStart = 0.38;
const appIndependentPageTransitionDuration = Duration(milliseconds: 176);
const appIndependentPageReverseTransitionDuration = Duration(milliseconds: 128);

/// Independent-page motion calibrated from the supplied Google Play recording.
///
/// This is a fade-through transition, not a side swipe. The supplied recording
/// keeps page geometry stationary during both push and pop. Push briefly
/// exposes the shared surface between the outgoing and incoming fades; pop
/// overlaps the foreground fade-out with the background recovery slightly.
class AppIndependentPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppIndependentPageTransitionsBuilder();

  @override
  Duration get transitionDuration => appIndependentPageTransitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      appIndependentPageReverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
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
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: const Interval(
        appIndependentPagePopForegroundFadeCompletion,
        1,
        curve: Curves.linear,
      ),
    );
    final outgoingFade = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(
        0,
        appIndependentPageOutgoingFadeCompletion,
        curve: Curves.linear,
      ),
      reverseCurve: const Interval(
        0,
        1 - appIndependentPagePopBackgroundFadeStart,
        curve: Curves.easeInCubic,
      ),
    );

    return FadeTransition(
      key: const ValueKey('independent-page-incoming-fade'),
      opacity: incomingFade,
      child: FadeTransition(
        key: const ValueKey('independent-page-old-fade'),
        opacity: ReverseAnimation(outgoingFade),
        child: child,
      ),
    );
  }
}
