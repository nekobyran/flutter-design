import 'package:flutter/material.dart';

const appContentPageTransitionDuration = Duration(milliseconds: 220);

/// Shared page replacement for both top-level adaptive navigation and the
/// detail pane of wide master-detail layouts. Both call sites must use this
/// exact implementation so their page-change motion cannot drift apart.
class AppContentPageSwitcher extends StatelessWidget {
  const AppContentPageSwitcher({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : appContentPageTransitionDuration,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );
  }
}
