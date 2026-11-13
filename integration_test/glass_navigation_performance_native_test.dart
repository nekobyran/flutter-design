import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Verification-only Windows Profile harness. Keep this outside the package and
// standard template; the six FrameTiming summaries compare two real visits to
// the showcase's glass route using the same gestures and frame budgets.
const _catalogCard = ValueKey('control-card-app-liquid-glass-bottom-bar');
const _route = ValueKey('full-page-demo-app-liquid-glass-bottom-bar');
const _bottomBar = ValueKey('app-liquid-glass-bottom-bar');

Future<void> _pumpNativeFrames(WidgetTester tester, int frames) async {
  for (var frame = 0; frame < frames; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 16)),
    );
  }
}

void _expectSelected(WidgetTester tester, String label) {
  final node = tester.getSemantics(find.bySemanticsLabel(label));
  expect(
    node.flagsCollection.isSelected == Tristate.isTrue,
    isTrue,
    reason: '$label must report the selected tab state',
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('Windows glass navigation first and second visit frame timings', (
    tester,
  ) async {
    expect(Platform.isWindows, isTrue);
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);

    // The real showcase starts prewarming after its first frame. Record that
    // startup cost separately: navigation FrameTimings below are WARM samples.
    final glassReadyFromStart = Stopwatch()..start();
    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    expect(find.byKey(const ValueKey('control-catalog-grid')), findsOneWidget);
    final prewarmRemaining = Stopwatch()..start();
    final prewarm = AppLiquidGlassPage.prewarm();
    expect(identical(prewarm, AppLiquidGlassPage.prewarm()), isTrue);
    await tester.runAsync(() => prewarm);
    prewarmRemaining.stop();
    glassReadyFromStart.stop();

    final catalogScrollable = find.descendant(
      of: find.byKey(const ValueKey('control-catalog-grid')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(_catalogCard),
      320,
      scrollable: catalogScrollable.first,
      maxScrolls: 12,
    );
    await _pumpNativeFrames(tester, 8);
    expect(find.byKey(_catalogCard), findsOneWidget);

    for (var visit = 1; visit <= 2; visit++) {
      final label = visit == 1 ? 'first' : 'second';

      await binding.watchPerformance(() async {
        await tester.tap(find.byKey(_catalogCard));
        await _pumpNativeFrames(tester, 32);
      }, reportKey: 'glass_${label}_enter');

      expect(find.byKey(_route), findsOneWidget);
      expect(find.byType(AppLiquidGlassPage), findsOneWidget);
      expect(find.byKey(_bottomBar), findsOneWidget);

      // Let the native window be captured once the measured entrance ends.
      // Keep this real-time pause outside watchPerformance's FrameTimings.
      debugPrint(
        visit == 1 ? 'GLASS_NAV_CAPTURE_FIRST' : 'GLASS_NAV_CAPTURE_SECOND',
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );

      await binding.watchPerformance(() async {
        final searchTab = find.bySemanticsLabel('搜索');
        expect(searchTab, findsOneWidget);
        await tester.tap(searchTab);
        await _pumpNativeFrames(tester, 16);
        _expectSelected(tester, '搜索');
        final settingsTab = find.bySemanticsLabel('设置');
        expect(settingsTab, findsOneWidget);
        await tester.tap(settingsTab);
        await _pumpNativeFrames(tester, 16);
      }, reportKey: 'glass_${label}_tabs');
      _expectSelected(tester, '设置');

      final pageList = find.descendant(
        of: find.byType(AppLiquidGlassPage),
        matching: find.byType(ListView),
      );
      expect(pageList, findsOneWidget);
      final pageScrollable = find.descendant(
        of: pageList,
        matching: find.byType(Scrollable),
      );
      expect(pageScrollable, findsOneWidget);
      final position = tester.state<ScrollableState>(pageScrollable).position;
      expect(position.maxScrollExtent, greaterThan(0));
      final beforeScroll = position.pixels;
      await binding.watchPerformance(() async {
        await tester.fling(pageScrollable, const Offset(0, -420), 1000);
        await _pumpNativeFrames(tester, 36);
      }, reportKey: 'glass_${label}_scroll');
      expect(position.pixels, greaterThan(beforeScroll));

      // Leave through the showcase's actual page-header back action, then
      // revisit the same catalog card with a newly mounted glass page.
      await tester.tap(find.byKey(const ValueKey('app-page-header-auto-back')));
      await _pumpNativeFrames(tester, 32);
      expect(find.byType(AppLiquidGlassPage), findsNothing);
      expect(find.byKey(_catalogCard), findsOneWidget);
    }

    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['glass_navigation_context'] = <String, dynamic>{
      'platform': Platform.operatingSystem,
      'mode': 'profile',
      'navigation_sampling': 'warm_after_shader_prewarm',
      'glass_ready_from_showcase_start_ms':
          glassReadyFromStart.elapsedMilliseconds,
      'prewarm_remaining_after_first_frame_ms':
          prewarmRemaining.elapsedMilliseconds,
      'visits': 2,
      'frame_intervals_ms': 16,
      'entrance_frames': 32,
      'tab_frames_per_selection': 16,
      'scroll_frames': 36,
    };
    expect(tester.takeException(), isNull);
  });
}
