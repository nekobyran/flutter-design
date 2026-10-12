import 'package:flutter/material.dart';

/// Keeps the official Material [Slider]'s value-indicator portal in its own
/// overlay, so incremental route semantics never serialize an orphan node.
///
/// The child retains Flutter's painting, gestures, keyboard actions and
/// adjustable semantics. This is the local overlay ownership solution from
/// flutter/flutter#190357; no engine patch or semantics exclusion is needed.
class AppSliderOverlay extends StatelessWidget {
  const AppSliderOverlay({super.key, required this.child});

  final Slider child;

  @override
  Widget build(BuildContext context) => Overlay.wrap(
    alwaysSizeToContent: true,
    clipBehavior: Clip.none,
    child: child,
  );
}
