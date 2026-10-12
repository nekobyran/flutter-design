import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Android external island uses special overlay permission and bounded window',
    () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      final activity = File(
        'android/app/src/main/kotlin/cc/nekobyran/flutter_design/MainActivity.kt',
      ).readAsStringSync();
      final overlay = File(
        'android/app/src/main/kotlin/cc/nekobyran/flutter_design/DynamicIslandMessageOverlay.kt',
      ).readAsStringSync();

      expect(manifest, contains('android.permission.SYSTEM_ALERT_WINDOW'));
      expect(activity, contains('app.standard/dynamic_island_message'));
      expect(activity, contains('Settings.ACTION_MANAGE_OVERLAY_PERMISSION'));
      expect(activity, contains('"show"'));
      expect(activity, contains('"hide"'));
      expect(overlay, contains('TYPE_APPLICATION_OVERLAY'));
      expect(overlay, contains('FLAG_NOT_FOCUSABLE'));
      expect(overlay, contains('FLAG_NOT_TOUCH_MODAL'));
      expect(overlay, contains('COMPACT_WIDTH_DP = 120f'));
      expect(overlay, contains('MESSAGE_WIDTH_DP = 330f'));
      expect(overlay, contains('CONTENT_ENTER_DURATION_MS = 220L'));
      expect(overlay, contains('CONTENT_EXIT_DURATION_MS = 280L'));
    },
  );

  test(
    'Kotlin Design dynamic island keeps the shared motion/catalog contract',
    () {
      final kotlin = File(
        'artifacts/kotlin-app-design/assets/widgets/AppDynamicIslandMessage.kt',
      ).readAsStringSync();
      final composeRules = File(
        'artifacts/kotlin-app-design/references/compose-material3.md',
      ).readAsStringSync();
      final motionRules = File(
        'artifacts/kotlin-app-design/references/motion-performance.md',
      ).readAsStringSync();

      for (final token in [
        'CompactWidthDp = 120f',
        'CompactHeightDp = 27f',
        'MessageWidthDp = 330f',
        'MessageHeightDp = 82f',
        'ContentEnterMillis = 220L',
        'ContentExitMillis = 280L',
        'SpringStiffness = 0.10f',
        'SpringDamping = 0.68f',
        'ReverseMomentumRetention = 0.35f',
        'RetargetVelocityDistanceRatio = 0.20f',
        'LiveRegionMode.Polite',
      ]) {
        expect(kotlin, contains(token));
      }
      expect(composeRules, contains('AppDynamicIslandMessage'));
      expect(composeRules, contains('do not hard-code a catalog count'));
      expect(composeRules, contains('AppLiquidGlassBottomBar'));
      expect(motionRules, contains('120x27dp'));
      expect(motionRules, contains('330x82dp'));
    },
  );

  test(
    'Windows external island is topmost no-activate tool window with transparent hit testing',

    () {
      final bridge = File(
        'plugin/flutter_design_windows/windows/'
        'dynamic_island_message_bridge.cpp',
      ).readAsStringSync();
      final cmake = File(
        'plugin/flutter_design_windows/windows/CMakeLists.txt',
      ).readAsStringSync();
      final flutterWindow = File(
        'plugin/flutter_design_windows/windows/'
        'flutter_design_windows_plugin.cpp',
      ).readAsStringSync();

      for (final token in [
        'WS_EX_TOPMOST',
        'WS_EX_TOOLWINDOW',
        'WS_EX_NOACTIVATE',
        'WS_EX_LAYERED',
        'HTTRANSPARENT',
        'kCompactWidth = 120.0f',
        'kMessageWidth = 330.0f',
        'kSpringStiffness = 0.10f',
        'kSpringDamping = 0.68f',
        'kContentEnterDuration = std::chrono::milliseconds(220)',
        'kContentExitDuration = std::chrono::milliseconds(280)',
      ]) {
        expect(bridge, contains(token));
      }
      expect(cmake, contains('dynamic_island_message_bridge.cpp'));
      expect(flutterWindow, contains('DynamicIslandMessageBridge'));
    },
  );
}
