import 'package:flutter/material.dart';

/// Google Play independent-page motion calibrated from the user supplied video.
///
/// The first video-matched implementation (`a81f07d`) got the forward motion
/// substantially right: the current page moves left while fading and the new
/// page enters from the right. Re-analysis of six repeated push/pop cycles in
/// the ~62.6 fps recording confirms the horizontal travel is about 16% of the
/// viewport (for example the detail back button moves roughly 176px on a
/// 1080px-wide frame during pop).
///
/// Push deliberately preserves that successful baseline. Pop is independently
/// calibrated because the reference is not a strict time-reversal: the detail
/// page exits right quickly, while the page underneath returns from the left
/// with a much longer cubic tail.
const appIndependentPageTranslationFraction = 0.16;

/// Push keeps the successful 0.16W shared-axis motion, but the old page fade is
/// held slightly longer than the historical 38% calibration so the new surface
/// never drops to an obvious underlay-only flash before the incoming page is
/// readable.
const appIndependentPageOutgoingFadeCompletion = 0.58;
const appIndependentPageIncomingFadeStart = 0.0;
const appIndependentPageIncomingFadeCompletion = 0.85;

/// Pop foreground motion finishes in roughly the first 64-66ms of a 300ms pop.
const appIndependentPagePopForegroundMotionCompletion = 0.22;

/// Pop foreground fade remains visible slightly longer than its horizontal
/// travel, reaching transparent at roughly 78ms.
const appIndependentPagePopForegroundFadeCompletion = 0.26;

/// The lower page begins becoming visibly readable after the first ~45ms and
/// then recovers with a long ease-in-cubic tail.
const appIndependentPagePopBackgroundFadeStart = 0.15;
const appIndependentPagePopBackgroundFadeCompletion = 1.0;

const appIndependentPageTransitionDuration = Duration(milliseconds: 260);
const appIndependentPageReverseTransitionDuration = Duration(milliseconds: 300);

/// Shared-axis independent-page transition matched to the supplied Google Play
/// recording.
///
/// Forward/push intentionally matches the earliest successful implementation:
/// - incoming page: +0.16W -> 0;
/// - outgoing page: 0 -> -0.16W;
/// - both use emphasized shared-axis motion;
/// - outgoing fade overlaps the incoming fade to avoid an underlay flash;
/// - incoming fade starts immediately and completes by 85%, so text is visible
///   in the first rendered frames instead of appearing late.
///
/// Pop is intentionally asymmetric:
/// - foreground detail moves 0 -> +0.16W in a short leading phase and fades;
/// - background page moves -0.16W -> 0 over the full reverse using easeInCubic;
/// - background fade recovery has the same long-tail character.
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
      appIndependentPageReverseTransitionDuration;

  Animation<double> _incomingMotion(Animation<double> animation) {
    return CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: const Interval(
        1 - appIndependentPagePopForegroundMotionCompletion,
        1,
        curve: Curves.easeOutSine,
      ),
    );
  }

  Animation<double> _incomingFade(Animation<double> animation) {
    return CurvedAnimation(
      parent: animation,
      curve: const Interval(
        appIndependentPageIncomingFadeStart,
        appIndependentPageIncomingFadeCompletion,
        curve: Curves.easeOutCubic,
      ),
      reverseCurve: const Interval(
        1 - appIndependentPagePopForegroundFadeCompletion,
        1,
        curve: Curves.easeOutSine,
      ),
    );
  }

  Animation<double> _outgoingMotion(Animation<double> secondaryAnimation) {
    return CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeInOutCubicEmphasized,
      // Feature tracking in the video fits this cubic return closely: the old
      // page travels quickly at first and then settles for most of the pop.
      reverseCurve: Curves.easeInCubic,
    );
  }

  Animation<double> _outgoingFade(Animation<double> secondaryAnimation) {
    return CurvedAnimation(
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
  }

  /// Whether the transition being built belongs to the navigator's first
  /// (root) route.
  ///
  /// The root route owns the window-level mica/acrylic surface: its Scaffold is
  /// the single translucent layer that lets the native Windows backdrop show
  /// through. An opaque transition underlay sits *behind* that translucent
  /// Scaffold and fills it in, which erases the backdrop for the whole app, so
  /// the root route must keep a fully transparent underlay. Non-root routes keep
  /// the opaque underlay that prevents an underlay-only flash during the fade
  /// gap.
  ///
  /// [isFirstRoute] is the explicit answer when the caller already holds the
  /// route (the [buildTransitions] path). The delegated path has no route
  /// argument, and both `buildTransitions` and `receivedTransition` are invoked
  /// with the receiving route's own scope context, so
  /// [ModalRoute.of] resolves the route the transition belongs to.
  static bool _isRootRoute(BuildContext context, {bool? isFirstRoute}) {
    if (isFirstRoute != null) return isFirstRoute;
    return ModalRoute.of(context)?.isFirst ?? false;
  }

  Color _routeSurface(BuildContext context, {bool? isFirstRoute}) {
    if (_isRootRoute(context, isFirstRoute: isFirstRoute)) {
      return Colors.transparent;
    }
    final theme = Theme.of(context);
    final scaffold = theme.scaffoldBackgroundColor;
    return scaffold.a == 0 ? theme.colorScheme.surface : scaffold;
  }

  Widget buildOutgoingTransition(
    BuildContext context,
    Animation<double> secondaryAnimation,
    Widget child, {
    bool? isFirstRoute,
  }) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          key: const ValueKey('independent-page-surface-underlay'),
          child: ColoredBox(
            color: _routeSurface(context, isFirstRoute: isFirstRoute),
          ),
        ),
        FadeTransition(
          key: const ValueKey('independent-page-old-fade'),
          opacity: ReverseAnimation(_outgoingFade(secondaryAnimation)),
          child: AppPixelSnappedSlideTransition(
            key: const ValueKey('independent-page-outgoing-slide'),
            position: _outgoing.animate(_outgoingMotion(secondaryAnimation)),
            child: child,
          ),
        ),
      ],
    );
  }

  Widget buildPageTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child, {
    bool? isFirstRoute,
  }) {
    if (MediaQuery.maybeOf(context)?.disableAnimations == true) {
      return child;
    }
    return FadeTransition(
      key: const ValueKey('independent-page-incoming-fade'),
      opacity: _incomingFade(animation),
      child: AppPixelSnappedSlideTransition(
        key: const ValueKey('independent-page-incoming-cover'),
        position: _incoming.animate(_incomingMotion(animation)),
        child: buildOutgoingTransition(
          context,
          secondaryAnimation,
          child,
          isFirstRoute: isFirstRoute,
        ),
      ),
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
    return buildPageTransition(
      context,
      animation,
      secondaryAnimation,
      child,
      // The route object is authoritative here, so the root/opaque underlay
      // decision never depends on inherited-widget resolution.
      isFirstRoute: route.isFirst,
    );
  }

  /// Custom PageRouteBuilder routes do not always establish the same
  /// MaterialPageRoute-to-MaterialPageRoute secondary-animation relationship.
  /// Supplying the outgoing half as a delegated transition keeps the route
  /// underneath on the same shared-axis contract without changing the
  /// foreground route's custom transition.
  ///
  /// This callback receives the *receiving* route's scope context (Flutter
  /// invokes `receivedTransition` from that route's own `_ModalScope`), so the
  /// root-route underlay decision resolves through [ModalRoute.of] here.
  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        bool allowSnapshotting,
        Widget? child,
      ) {
        if (child == null) return null;
        return buildOutgoingTransition(context, secondaryAnimation, child);
      };
}

/// PageRouteBuilder variant for routes that genuinely need a custom transition
/// path (for example the settings master-detail orientation morph). Ordinary
/// independent pages should prefer MaterialPageRoute so the platform theme and
/// secondary-animation relationship remain native to the shared transition.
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
                     .buildPageTransition(
                       context,
                       animation,
                       secondaryAnimation,
                       child,
                     ),
       );

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      const AppIndependentPageTransitionsBuilder().delegatedTransition;
}

/// Slide transition for text-heavy independent pages.
///
/// Flutter's stock [SlideTransition] expresses movement as a fractional offset,
/// which can put glyphs on half physical pixels during route animation. On dense
/// Chinese text this can look like a brief text flicker even when the opacity
/// and route surfaces are correct. This widget keeps the same fractional motion
/// contract but snaps the resolved translation to the device pixel grid.
class AppPixelSnappedSlideTransition extends AnimatedWidget {
  const AppPixelSnappedSlideTransition({
    super.key,
    required Animation<Offset> position,
    this.transformHitTests = true,
    required this.child,
  }) : super(listenable: position);

  Animation<Offset> get position => listenable as Animation<Offset>;

  final bool transformHitTests;
  final Widget child;

  double _snap(double logicalPixels, double devicePixelRatio) {
    if (devicePixelRatio <= 0 || !devicePixelRatio.isFinite) {
      return logicalPixels;
    }
    return (logicalPixels * devicePixelRatio).round() / devicePixelRatio;
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (!size.width.isFinite || !size.height.isFinite) {
          return FractionalTranslation(
            translation: position.value,
            transformHitTests: transformHitTests,
            child: RepaintBoundary(child: child),
          );
        }
        final offset = Offset(
          _snap(position.value.dx * size.width, dpr),
          _snap(position.value.dy * size.height, dpr),
        );
        return Transform.translate(
          offset: offset,
          transformHitTests: transformHitTests,
          child: RepaintBoundary(child: child),
        );
      },
    );
  }
}
