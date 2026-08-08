import 'package:flutter/material.dart';

/// Shared transition for replacing the detail page inside a wide master-detail
/// layout without moving the master pane or the outer detail surface.
///
/// The outgoing detail fades first, then the incoming detail fades in. This
/// keeps the wide layout spatially stable while still making the detail-page
/// change visible.
class AppDetailPageSwitcher extends StatelessWidget {
  const AppDetailPageSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }

    return AnimatedSwitcher(
      key: const ValueKey('master-detail-page-switcher'),
      duration: duration,
      reverseDuration: duration,
      switchInCurve: const Interval(0.42, 1, curve: Curves.easeOutCubic),
      switchOutCurve: const Interval(0.58, 1, curve: Curves.easeInCubic),
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          fit: StackFit.expand,
          children: [...previousChildren, ?currentChild],
        );
      },
      transitionBuilder: (child, animation) {
        return FadeTransition(
          key: ValueKey('master-detail-fade-${child.key}'),
          opacity: animation,
          child: child,
        );
      },
      child: child,
    );
  }
}
