import 'package:flutter/widgets.dart';

import 'fd_pixel_grid.dart';

@immutable
class FdDesktopMetrics {
  const FdDesktopMetrics({
    required this.devicePixelRatio,
    required this.logicalSize,
  });

  factory FdDesktopMetrics.of(BuildContext context) {
    final media = MediaQuery.of(context);
    return FdDesktopMetrics(
      devicePixelRatio: media.devicePixelRatio,
      logicalSize: media.size,
    );
  }

  final double devicePixelRatio;
  final Size logicalSize;

  double get physicalPixel => FdPixelGrid.physicalPixel(devicePixelRatio);
  double get hairline => physicalPixel;

  double snap(double logicalPixels) =>
      FdPixelGrid.snap(logicalPixels, devicePixelRatio);
}
