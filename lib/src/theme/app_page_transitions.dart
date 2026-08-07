import 'package:flutter/material.dart';

/// Google Play reference-video calibration.
///
/// The captured transition is roughly 250-260ms. The outgoing page moves left
/// by only a small fraction while fading quickly; the incoming page moves in
/// from the right and remains dim until the outgoing page is nearly gone.
const appIndependentPageTranslationFraction = 0.16;
const appIndependentPageOutgoingFadeCompletion = 0.38;
const appIndependentPageIncomingFadeStart = 0.32;
const appIndependentPageIncomingFadeCompletion = 0.85;
const appIndependentPagePopForegroundFadeCompletion = 0.48;
const appIndependentPagePopBackgroundFadeStart = 0.06;
const appIndependentPagePopBackgroundFadeCompletion = 0.66;
const appIndependentPageTransitionDuration = Duration(milliseconds: 260);

/// Independent-page motion calibrated from the supplied Google Play recording.
///
/// This is a fade-forwards/fade-through transition, not a full-page side swipe:
/// the old route shifts slightly left and fades first, then the new route
/// finishes a short right-to-left movement while fading in. Pop reverses the
/// same foreground/background roles.
class AppIndependentPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppIndependentPageTransitionsBuilder();

  static final _incoming = Tween<Offset>(
    begin: const Offset(appIndependentPageTranslationFraction, 0),
    end: Offset.zero,
  );
  static final _outgoing = Tween<Offset>(
    begin: Offset.zero,
    end: const Offset(-appIndependentPageTranslationFraction, 0),
  );

  @override
  Duration get transitionDuration => appIndependentPageTransitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      appIndependentPageTransitionDuration;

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

    final incomingMotion = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: Curves.easeInOutCubicEmphasized.flipped,
    );
    final outgoingMotion = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: Curves.easeInOutCubicEmphasized.flipped,
    );
    final incomingFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(
        appIndependentPageIncomingFadeStart,
        appIndependentPageIncomingFadeCompletion,
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: const Interval(
        1 - appIndependentPagePopForegroundFadeCompletion,
        1,
        curve: Curves.easeOutCubic,
      ),
    );
    final outgoingFade = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(
        0,
        appIndependentPageOutgoingFadeCompletion,
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: const Interval(
        1 - appIndependentPagePopBackgroundFadeCompletion,
        1 - appIndependentPagePopBackgroundFadeStart,
        curve: Curves.easeInCubic,
      ),
    );

    return FadeTransition(
      key: const ValueKey('independent-page-incoming-fade'),
      opacity: incomingFade,
      child: SlideTransition(
        key: const ValueKey('independent-page-incoming-cover'),
        position: _incoming.animate(incomingMotion),
        child: FadeTransition(
          key: const ValueKey('independent-page-old-fade'),
          opacity: ReverseAnimation(outgoingFade),
          child: SlideTransition(
            key: const ValueKey('independent-page-outgoing-slide'),
            position: _outgoing.animate(outgoingMotion),
            child: child,
          ),
        ),
      ),
    );
  }
}
