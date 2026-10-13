import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

class _Harness extends StatefulWidget {
  const _Harness({required this.onReady, this.reduceMotion = false});
  final ValueChanged<AppMotionEffectController> onReady;
  final bool reduceMotion;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> with TickerProviderStateMixin {
  late final AppMotionEffectController controller;

  @override
  void initState() {
    super.initState();
    controller = AppMotionEffectController(vsync: this);
    widget.onReady(controller);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: widget.reduceMotion),
      child: Center(
        child: AppMotionEffects.controlled(
          controller: controller,
          child: const SizedBox(width: 100, height: 80),
        ),
      ),
    ),
  );
}

void main() {
  test('damping presets have their actual physical regimes', () {
    for (final damping in AppMotionDamping.values) {
      final simulation = SpringSimulation(damping.spring(), 0, 1, 0);
      expect(simulation.type, switch (damping) {
        AppMotionDamping.underdamped => SpringType.underDamped,
        AppMotionDamping.critical => SpringType.criticallyDamped,
        AppMotionDamping.overdamped => SpringType.overDamped,
      });
      final positions = [
        for (var frame = 0; frame <= 120; frame++) simulation.x(frame / 60),
      ];
      if (damping == AppMotionDamping.underdamped) {
        expect(positions.any((value) => value > 1.01), isTrue);
      } else {
        expect(positions.every((value) => value <= 1), isTrue);
      }
      expect(positions.last, closeTo(1, .00001));
    }
  });

  testWidgets('redirect carries the current position and velocity', (
    tester,
  ) async {
    late AppMotionEffectController controller;
    await tester.pumpWidget(_Harness(onReady: (value) => controller = value));
    controller.animateTo(const AppMotionValues(offset: Offset(200, 0)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 64));
    final position = controller.value.offset.dx;
    final velocity = controller.velocity.offset.dx;
    expect(velocity, greaterThan(0));

    controller.animateTo(const AppMotionValues(offset: Offset(-100, 0)));
    expect(controller.value.offset.dx, closeTo(position, 1e-10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final continued = SpringSimulation(
      AppMotionDamping.critical.spring(),
      position,
      -100,
      velocity,
    );
    expect(controller.value.offset.dx, closeTo(continued.x(.016), .0001));
    await tester.pumpAndSettle();
    expect(controller.value.offset.dx, -100);
    expect(controller.isAnimating, isFalse);
  });

  testWidgets('all paint channels converge without replacing child state', (
    tester,
  ) async {
    final childKey = GlobalKey<_CounterState>();
    var target = const AppMotionValues();
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return AppMotionEffects(
                target: target,
                damping: AppMotionDamping.underdamped,
                child: _Counter(key: childKey),
              );
            },
          ),
        ),
      ),
    );
    final originalState = childKey.currentState;
    final originalSize = tester.getSize(find.byType(_Counter));
    update(() {
      target = const AppMotionValues(
        opacity: .4,
        offset: Offset(30, 20),
        borderRadius: 24,
        scale: .8,
        rotation: .5,
      );
    });
    await tester.pumpAndSettle();
    expect(childKey.currentState, same(originalState));
    expect(tester.getSize(find.byType(_Counter)), originalSize);
    final opacity = tester.widget<Opacity>(
      find.descendant(
        of: find.byType(AppMotionEffects),
        matching: find.byType(Opacity),
      ),
    );
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(opacity.opacity, .4);
    expect(clip.borderRadius, BorderRadius.circular(24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('opacity and radius remain legal during underdamped overshoot', (
    tester,
  ) async {
    late AppMotionEffectController controller;
    await tester.pumpWidget(_Harness(onReady: (value) => controller = value));
    controller.jumpTo(const AppMotionValues(opacity: 0, borderRadius: 24));
    controller.animateTo(
      const AppMotionValues(),
      damping: AppMotionDamping.underdamped,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.value.opacity, greaterThan(1));
    expect(controller.value.borderRadius, lessThan(0));
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      BorderRadius.zero,
    );
    expect(tester.takeException(), isNull);
    controller.jumpTo(const AppMotionValues(opacity: 0));
    await tester.pump();
    final ignore = find.descendant(
      of: find.byType(AppMotionEffects),
      matching: find.byType(IgnorePointer),
    );
    expect(tester.widget<IgnorePointer>(ignore).ignoring, isTrue);
  });

  testWidgets('reduced motion immediately settles every effect', (
    tester,
  ) async {
    late AppMotionEffectController controller;
    await tester.pumpWidget(_Harness(onReady: (value) => controller = value));
    const target = AppMotionValues(
      offset: Offset(120, 24),
      opacity: .2,
      scale: .5,
      rotation: 1,
      borderRadius: 16,
    );
    controller.animateTo(target, damping: AppMotionDamping.overdamped);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));
    await tester.pumpWidget(
      _Harness(onReady: (value) => controller = value, reduceMotion: true),
    );
    expect(controller.value.matches(target), isTrue);
    expect(controller.isAnimating, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
  });
}

class _Counter extends StatefulWidget {
  const _Counter({super.key});
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const SizedBox(width: 100, height: 80);
}
