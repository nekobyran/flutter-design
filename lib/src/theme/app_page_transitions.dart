import 'package:flutter/material.dart';

/// Independent-page motion: the entering page stays opaque and covers the old
/// page, while only the old page moves left and fades. Pop is the exact reverse.
class AppIndependentPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppIndependentPageTransitionsBuilder();

  static final _incoming = Tween<Offset>(begin: Offset(1, 0), end: Offset.zero);
  static final _outgoing = Tween<Offset>(
    begin: Offset.zero,
    end: Offset(-1, 0),
  );

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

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
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final outgoingAnimation = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SlideTransition(
      key: const ValueKey('independent-page-outgoing-slide'),
      position: _outgoing.animate(outgoingAnimation),
      child: FadeTransition(
        key: const ValueKey('independent-page-old-fade'),
        opacity: ReverseAnimation(outgoingAnimation),
        child: SlideTransition(
          key: const ValueKey('independent-page-incoming-cover'),
          position: _incoming.animate(incomingAnimation),
          child: child,
        ),
      ),
    );
  }
}
