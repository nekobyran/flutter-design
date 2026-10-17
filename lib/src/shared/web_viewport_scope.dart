import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

// Internal root-shell adapter. It stays mounted when the keyboard opens or
// closes so the Navigator and its editors keep their state.
class WebViewportScope extends StatelessWidget {
  const WebViewportScope({
    super.key,
    required this.bottomInset,
    required this.child,
  });

  final ValueListenable<double> bottomInset;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: bottomInset,
    child: child,
    builder: (context, observedInset, child) {
      final media = MediaQuery.of(context);
      final bottom = math.max(media.viewInsets.bottom, observedInset);
      final additionalInset = bottom - media.viewInsets.bottom;
      return MediaQuery(
        data: media.copyWith(
          viewInsets: media.viewInsets.copyWith(bottom: bottom),
          padding: media.padding.copyWith(
            bottom: math.max(0, media.padding.bottom - additionalInset),
          ),
        ),
        child: child!,
      );
    },
  );
}
