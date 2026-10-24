import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/app_page_transitions.dart';

const appMasterDetailPageTransitionDuration = Duration(milliseconds: 260);
const appMasterDetailPageReverseTransitionDuration = Duration(
  milliseconds: 300,
);
const appMasterDetailPageSurfaceFadeCompletion = 0.82;

/// Independent detail route used by standard route-style master-detail pages.
///
/// It owns both the ordinary compact master -> detail transition and the
/// compact/wide geometry morph. The incoming detail surface is part of the
/// fading child, so its background becomes visible progressively while the page
/// is still travelling instead of appearing as an opaque slab before/after the
/// motion.
///
/// [entryOriginLeft] is the wide detail pane's global left edge when a wide
/// detail becomes a compact route after a breakpoint change. [targetPaneRect]
/// supplies the current wide detail geometry for the reverse compact -> wide
/// collapse. Call [collapseToPane] when the compact host becomes wide.
class AppMasterDetailPageRoute<T> extends PageRouteBuilder<T> {
  // ignore: use_super_parameters
  AppMasterDetailPageRoute({
    required RoutePageBuilder pageBuilder,
    RouteSettings? settings,
    this.entryOriginLeft,
    this.targetPaneRect,
    Duration transitionDuration = appMasterDetailPageTransitionDuration,
    Duration reverseTransitionDuration =
        appMasterDetailPageReverseTransitionDuration,
  }) : super(
         settings: settings,
         opaque: false,
         barrierDismissible: false,
         barrierColor: Colors.transparent,
         maintainState: true,
         transitionDuration: transitionDuration,
         reverseTransitionDuration: reverseTransitionDuration,
         pageBuilder: pageBuilder,
         transitionsBuilder: (context, animation, secondaryAnimation, child) =>
             _AppMasterDetailRouteTransitionHost(
               animation: animation,
               entryOriginLeft: entryOriginLeft,
               targetPaneRect: targetPaneRect,
               child: child,
             ),
       );

  final double? entryOriginLeft;
  final ValueListenable<Rect?>? targetPaneRect;

  final ValueNotifier<bool> _collapseToPane = ValueNotifier<bool>(false);

  /// Starts the reverse geometry transition into the current wide detail pane,
  /// then pops this route on the next frame.
  void collapseToPane(BuildContext routeContext) {
    if (_collapseToPane.value) return;
    _collapseToPane.value = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isActive && routeContext.mounted) {
        Navigator.of(routeContext).pop();
      }
    });
  }

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      const AppIndependentPageTransitionsBuilder().delegatedTransition;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }
    return ValueListenableBuilder<bool>(
      valueListenable: _collapseToPane,
      builder: (context, collapse, _) {
        final orientationEntry =
            entryOriginLeft != null &&
            animation.status != AnimationStatus.reverse;
        if (!collapse && !orientationEntry) {
          return AppMasterDetailRouteTransition(
            animation: animation,
            child: child,
          );
        }

        final listenable = targetPaneRect;
        if (listenable == null) {
          return AppMasterDetailRouteTransition(
            animation: animation,
            originLeft: entryOriginLeft ?? 0,
            child: child,
          );
        }
        return ValueListenableBuilder<Rect?>(
          valueListenable: listenable,
          builder: (context, targetRect, _) {
            final originLeft = collapse
                ? targetRect?.left ?? entryOriginLeft ?? 0
                : entryOriginLeft ?? 0;
            return AppMasterDetailRouteTransition(
              animation: animation,
              originLeft: originLeft,
              child: child,
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _collapseToPane.dispose();
    super.dispose();
  }
}

class _AppMasterDetailRouteTransitionHost extends StatelessWidget {
  const _AppMasterDetailRouteTransitionHost({
    required this.animation,
    required this.entryOriginLeft,
    required this.targetPaneRect,
    required this.child,
  });

  final Animation<double> animation;
  final double? entryOriginLeft;
  final ValueListenable<Rect?>? targetPaneRect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // PageRouteBuilder requires a transitionsBuilder at construction time.
    // AppMasterDetailPageRoute overrides buildTransitions with the route-owned
    // collapse state, so this host is only a construction-time placeholder.
    return child;
  }
}

/// Shared visual primitive for master-detail route motion.
///
/// With [originLeft] omitted, the detail page uses the same 16% horizontal
/// shared-axis distance as independent page navigation. With [originLeft]
/// supplied, the route travels between that absolute pane edge and x=0.
///
/// The entire detail subtree fades, including its Material/Scaffold surface.
/// This is intentional: the detail background itself must appear progressively
/// during travel.
class AppMasterDetailRouteTransition extends StatelessWidget {
  const AppMasterDetailRouteTransition({
    super.key,
    required this.animation,
    required this.child,
    this.originLeft,
  });

  final Animation<double> animation;
  final Widget child;
  final double? originLeft;

  double _snap(double value, double dpr) {
    if (!dpr.isFinite || dpr <= 0) return value;
    return (value * dpr).round() / dpr;
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1;
    final motion = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: Curves.easeOutCubic,
    );
    final surfaceOpacity = CurvedAnimation(
      parent: animation,
      curve: const Interval(
        0,
        appMasterDetailPageSurfaceFadeCompletion,
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: Curves.easeInCubic,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 0;
        return AnimatedBuilder(
          animation: motion,
          child: RepaintBoundary(child: child),
          builder: (context, child) {
            final travel =
                originLeft ?? width * appIndependentPageTranslationFraction;
            final dx = _snap(travel * (1 - motion.value), dpr);
            return Transform.translate(
              key: const ValueKey('app-master-detail-route-translate'),
              offset: Offset(dx, 0),
              child: FadeTransition(
                key: const ValueKey('app-master-detail-route-surface-fade'),
                opacity: surfaceOpacity,
                child: child,
              ),
            );
          },
        );
      },
    );
  }
}
