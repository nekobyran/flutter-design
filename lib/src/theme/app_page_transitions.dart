import 'package:flutter/material.dart';

const appIndependentPageOutgoingDistance = 1 / 3;
const appIndependentPageIncomingCompletion = 0.82;
const appIndependentPageFadeCompletion = 0.60;

/// Independent-page motion: the opaque entering page covers slightly faster
/// than the old page moves by one-third and fades. Pop mirrors the directions
/// while preserving the same foreground/background timing roles.
class AppIndependentPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppIndependentPageTransitionsBuilder();

  static final _incoming = Tween<Offset>(begin: Offset(1, 0), end: Offset.zero);
  static final _outgoing = Tween<Offset>(
    begin: Offset.zero,
    end: const Offset(-appIndependentPageOutgoingDistance, 0),
  );

  @override
  Duration get transitionDuration => const Duration(milliseconds: 140);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 140);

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

    final incomingAnimation = CurvedAnimation(
      parent: animation,
      curve: const Interval(
        0,
        appIndependentPageIncomingCompletion,
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: const Interval(
        1 - appIndependentPageIncomingCompletion,
        1,
        curve: Curves.easeInCubic,
      ),
    );
    final outgoingMotionAnimation = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outgoingFadeAnimation = CurvedAnimation(
      parent: secondaryAnimation,
      curve: const Interval(
        0,
        appIndependentPageFadeCompletion,
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: const Interval(
        1 - appIndependentPageFadeCompletion,
        1,
        curve: Curves.easeInCubic,
      ),
    );

    return SlideTransition(
      key: const ValueKey('independent-page-outgoing-slide'),
      position: _outgoing.animate(outgoingMotionAnimation),
      child: FadeTransition(
        key: const ValueKey('independent-page-old-fade'),
        opacity: ReverseAnimation(outgoingFadeAnimation),
        child: SlideTransition(
          key: const ValueKey('independent-page-incoming-cover'),
          position: _incoming.animate(incomingAnimation),
          child: child,
        ),
      ),
    );
  }
}
