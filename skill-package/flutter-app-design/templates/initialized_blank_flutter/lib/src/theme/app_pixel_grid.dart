import 'dart:ui';

abstract final class AppPixelGrid {
  static double physicalPixel(double devicePixelRatio) {
    if (devicePixelRatio <= 0 || !devicePixelRatio.isFinite) return 1;
    return 1 / devicePixelRatio;
  }

  static double snap(double logicalPixels, double devicePixelRatio) {
    if (devicePixelRatio <= 0 || !devicePixelRatio.isFinite) return logicalPixels;
    return (logicalPixels * devicePixelRatio).round() / devicePixelRatio;
  }

  static Offset snapOffset(Offset value, double devicePixelRatio) => Offset(
    snap(value.dx, devicePixelRatio),
    snap(value.dy, devicePixelRatio),
  );

  static Size snapSize(Size value, double devicePixelRatio) => Size(
    snap(value.width, devicePixelRatio),
    snap(value.height, devicePixelRatio),
  );

  static Rect snapRect(Rect value, double devicePixelRatio) => Rect.fromLTRB(
    snap(value.left, devicePixelRatio),
    snap(value.top, devicePixelRatio),
    snap(value.right, devicePixelRatio),
    snap(value.bottom, devicePixelRatio),
  );
}
