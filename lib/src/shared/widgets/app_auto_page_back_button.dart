import 'package:flutter/material.dart';

/// Page-level back affordance driven by the surrounding route.
///
/// Flutter's [AppBar] shows its automatic leading when
/// [ModalRoute.impliesAppBarDismissal] is true: the route has an active route
/// below it, or it handles the pop internally through a local history entry.
/// The button follows the same rule and disappears while the route is not
/// dismissible, so a root page keeps its leading area empty. A press uses
/// [Navigator.maybePop], the same path as the platform back gesture.
class AppAutoPageBackButton extends StatelessWidget {
  const AppAutoPageBackButton({super.key, this.onPressed, this.tooltip = '返回'});

  /// Whether the route around [context] should show a page-level back button.
  static bool isAvailable(BuildContext context) =>
      ModalRoute.of(context)?.impliesAppBarDismissal ?? false;

  /// Replaces the default [Navigator.maybePop] press handling.
  final VoidCallback? onPressed;

  final String tooltip;

  @override
  Widget build(BuildContext context) {
    if (!isAvailable(context)) {
      return const SizedBox.shrink();
    }
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed ?? () => Navigator.maybePop(context),
      icon: const Icon(Icons.arrow_back_rounded),
    );
  }
}
