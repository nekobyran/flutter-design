import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter_design/flutter_design.dart';

/// Prewarm the same public glass future used by the showcase, with its Windows
/// shader policy, before tests that exercise unrelated showcase interactions.
Future<void> prewarmShowcaseGlassForWidgetTests() async {
  final previousPlatform = debugDefaultTargetPlatformOverride;
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  try {
    await AppLiquidGlassPage.prewarm();
  } finally {
    debugDefaultTargetPlatformOverride = previousPlatform;
  }
}
