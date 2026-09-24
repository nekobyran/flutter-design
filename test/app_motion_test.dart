import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/motion/app_motion.dart';
import 'package:flutter_design/src/motion/app_motion_scene.dart';

void main() {
  test(
    'MorphProgress drives the shared property family and clears retarget velocity',
    () {
      const progress = MorphProgress(value: .5, velocity: 2);
      expect(progress.lerp(0, 100), 50);
      expect(progress.lerpScale(.8, 1), .9);
      expect(progress.lerpRadius(24, 8), 16);
      expect(progress.lerpBlur(0, 12), 6);
      expect(progress.lerpShadow(0, 20), 10);
      expect(progress.lerpClickExtent(40, 56), 48);
      expect(
        progress.lerpOffset(Offset.zero, const Offset(20, 10)),
        const Offset(10, 5),
      );
      expect(
        progress.lerpSize(const Size(100, 40), const Size(200, 80)),
        const Size(150, 60),
      );

      final reversed = progress.retarget(0);
      expect(reversed.value, .5);
      expect(reversed.velocity, 0);
    },
  );

  test(
    'linked channels keep spatial and effect progress independently addressable',
    () {
      const progress = MorphProgress(value: .4, velocity: 1.5);
      final channels = AppMotionChannels.linked(progress);
      expect(channels.spatial, same(progress));
      expect(channels.effects, same(progress));
      expect(channels.spatial.lerpScale(.9, 1), closeTo(.94, .0001));
      expect(channels.effects.lerpBlur(0, 10), closeTo(4, .0001));
    },
  );

  test('navigation travel uses one bounded decelerating curve', () {
    expect(
      AppMotionTokens.navigationIndicator.curve,
      AppMotionTokens.navigationMoveCurve,
    );
    expect(
      AppMotionTokens.navigationIndicator.reverseCurve,
      AppMotionTokens.navigationMoveCurve,
    );
    expect(
      AppMotionTokens.navigationSidebar.curve,
      AppMotionTokens.navigationMoveCurve,
    );
    expect(
      AppMotionTokens.navigationSidebar.reverseCurve,
      AppMotionTokens.navigationMoveCurve,
    );

    final curve = AppMotionTokens.navigationMoveCurve;
    final samples = <double>[
      curve.transform(.25),
      curve.transform(.50),
      curve.transform(.75),
      curve.transform(1),
    ];
    final deltas = <double>[
      samples[0],
      samples[1] - samples[0],
      samples[2] - samples[1],
      samples[3] - samples[2],
    ];
    expect(deltas[0], greaterThan(deltas[1]));
    expect(deltas[1], greaterThan(deltas[2]));
    expect(deltas[2], greaterThan(deltas[3]));
    for (final value in samples) {
      expect(value, inInclusiveRange(0.0, 1.0));
    }
  });

  test('fixed step motion clamps long frames and subdivides at 120Hz', () {
    const spec = AppMotionSpec(
      duration: Duration(milliseconds: 300),
      curve: Curves.easeOut,
      maxFrameDelta: Duration(milliseconds: 34),
      fixedStep: Duration(microseconds: 8333),
    );
    final result = AppMotionStepper.advance(
      spec: spec,
      value: 0,
      velocity: 0,
      target: 1,
      elapsed: const Duration(milliseconds: 220),
    );

    expect(result.consumed, const Duration(milliseconds: 34));
    expect(result.steps, 5);
    expect(result.value, greaterThan(0));
    expect(result.value, lessThanOrEqualTo(1));

    var boundedValue = .98;
    var boundedVelocity = 12.0;
    for (var frame = 0; frame < 8; frame += 1) {
      final bounded = AppMotionStepper.advance(
        spec: spec,
        value: boundedValue,
        velocity: boundedVelocity,
        target: 1,
        elapsed: const Duration(milliseconds: 34),
      );
      expect(bounded.value, inInclusiveRange(boundedValue, 1.0));
      boundedValue = bounded.value;
      boundedVelocity = bounded.velocity;
    }
    expect(boundedValue, 1);
    expect(boundedVelocity, 0);
  });

  testWidgets(
    'motion controller retargets from the visible state and honors reduced motion',
    (tester) async {
      final motion = AppMotionController(
        vsync: const TestVSync(),
        spec: AppMotionTokens.workspaceMorph,
      );
      addTearDown(motion.dispose);

      unawaited(motion.animateTo(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final mid = motion.value;
      expect(mid, greaterThan(0));
      expect(mid, lessThan(1));

      unawaited(motion.retarget(0));
      await tester.pump();
      for (var frame = 0; frame < 90 && motion.isAnimating; frame += 1) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(motion.value, closeTo(0, .001));

      motion.reduceMotion = true;
      await motion.animateTo(1);
      expect(motion.value, 1);
      expect(motion.isAnimating, isFalse);
    },
  );

  test('scene catalog covers all requested reusable motion families', () {
    expect(AppMotionScenes.definitions.length, 8);
    expect(
      AppMotionScenes.definitions.map((item) => item.scene).toSet(),
      AppMotionScene.values.toSet(),
    );
    expect(
      AppMotionScenes.of(AppMotionScene.dockLauncher).spec,
      AppMotionTokens.dockLauncher,
    );
    expect(
      AppMotionScenes.of(AppMotionScene.detachableSession).spec,
      AppMotionTokens.detachableTransition,
    );
  });

  testWidgets('scene motion can reverse before settle', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 480,
              child: AppMotionSceneDemo(scene: AppMotionScene.dockLauncher),
            ),
          ),
        ),
      ),
    );

    final scene = find.byKey(const ValueKey('motion-scene-dockLauncher'));
    double opacity() => tester
        .widgetList<Opacity>(
          find.descendant(of: scene, matching: find.byType(Opacity)),
        )
        .first
        .opacity;

    expect(opacity(), closeTo(.62, .001));
    await tester.tap(scene);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(opacity(), greaterThan(.62));
    expect(opacity(), lessThanOrEqualTo(1));

    await tester.tap(scene);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(opacity(), closeTo(.62, .03));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion settles a scene in the next frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: AppMotionSceneDemo(scene: AppMotionScene.connectedSurface),
          ),
        ),
      ),
    );

    final scene = find.byKey(const ValueKey('motion-scene-connectedSurface'));
    await tester.tap(scene);
    await tester.pump();

    final opacity = tester
        .widgetList<Opacity>(
          find.descendant(of: scene, matching: find.byType(Opacity)),
        )
        .first
        .opacity;
    expect(opacity, 1);
    final settledFrames = await tester.pumpAndSettle();
    expect(settledFrames, lessThanOrEqualTo(1));
    expect(tester.binding.transientCallbackCount, 0);
  });

  test('motion integration core stays below a 120Hz CPU budget', () {
    const iterations = 20000;
    final stopwatch = Stopwatch()..start();
    var value = 0.0;
    var velocity = 0.0;
    for (var i = 0; i < iterations; i += 1) {
      final step = AppMotionStepper.advance(
        spec: AppMotionTokens.workspaceMorph,
        value: value,
        velocity: velocity,
        target: i.isEven ? 1 : 0,
        elapsed: const Duration(milliseconds: 34),
      );
      value = step.value;
      velocity = step.velocity;
    }
    stopwatch.stop();
    final averageMicros = stopwatch.elapsedMicroseconds / iterations;
    // This measures the shared motion math only, not raster/GPU frame time.
    // Keeping it far below 8.33ms leaves the 120Hz frame budget to layout,
    // paint, compositing, and the platform embedder.
    debugPrint(
      'MOTION_CORE_AVG_US=${averageMicros.toStringAsFixed(2)} '
      'ITERATIONS=$iterations BUDGET_120HZ_US=8333',
    );

    expect(averageMicros, lessThan(8333));
  });
}
