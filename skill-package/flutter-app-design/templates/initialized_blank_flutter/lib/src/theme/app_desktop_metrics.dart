import 'package:flutter/widgets.dart';

import 'app_pixel_grid.dart';

@immutable
class AppDesktopMetrics {
  const AppDesktopMetrics({
    required this.devicePixelRatio,
    required this.logicalSize,
  });

  factory AppDesktopMetrics.of(BuildContext context) {
    final media = MediaQuery.of(context);
    return AppDesktopMetrics(
      devicePixelRatio: media.devicePixelRatio,
      logicalSize: media.size,
    );
  }

  final double devicePixelRatio;
  final Size logicalSize;

  double get physicalPixel => AppPixelGrid.physicalPixel(devicePixelRatio);
  double get hairline => physicalPixel;
  double snap(double logicalPixels) =>
      AppPixelGrid.snap(logicalPixels, devicePixelRatio);
}
