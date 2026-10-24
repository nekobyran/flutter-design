import 'package:flutter/material.dart';

const appContentPageTransitionDuration = Duration(milliseconds: 220);
const appContentPageTransitionOffset = 12.0;

/// Shared page replacement used by both top-level adaptive navigation and the
/// detail pane of wide master-detail layouts.
///
/// Keeping both call sites on this single implementation prevents their motion
/// timing or easing from drifting apart.
class AppContentPageSwitcher extends StatelessWidget {
  const AppContentPageSwitcher({
    super.key,
    required this.child,
    this.animateInitial = false,
  });

  final Widget child;

  /// Animates the first mounted child when a detail slot appears at a breakpoint.
  ///
  /// Keep this off for an already-visible content slot. It is intended for
  /// adaptive layouts whose detail slot is introduced by a breakpoint change.
  final bool animateInitial;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = reduceMotion
        ? Duration.zero
        : appContentPageTransitionDuration;
    final switcher = AnimatedSwitcher(
      key: const ValueKey('app-content-page-switcher'),
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final offset = Tween<Offset>(
          begin: const Offset(appContentPageTransitionOffset, 0),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: offset,
            child: child,
            builder: (context, child) => Transform.translate(
              key: const ValueKey('app-content-page-switcher-translation'),
              offset: offset.value,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
    if (!animateInitial || reduceMotion) return switcher;
    return TweenAnimationBuilder<double>(
      key: const ValueKey('app-content-page-switcher-initial-entry'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        key: const ValueKey('app-content-page-switcher-initial-opacity'),
        opacity: value,
        child: Transform.translate(
          key: const ValueKey('app-content-page-switcher-initial-translation'),
          offset: Offset(appContentPageTransitionOffset * (1 - value), 0),
          child: child,
        ),
      ),
      child: switcher,
    );
  }
}
