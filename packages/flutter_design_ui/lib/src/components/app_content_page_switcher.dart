import 'package:flutter/material.dart';

const appContentPageTransitionDuration = Duration(milliseconds: 220);

class AppContentPageSwitcher extends StatelessWidget {
  const AppContentPageSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return AnimatedSwitcher(
      key: const ValueKey('app-content-page-switcher'),
      duration: reduceMotion ? Duration.zero : appContentPageTransitionDuration,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}
