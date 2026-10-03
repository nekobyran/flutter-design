import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_anchored_dropdown.dart';
import 'package:flutter_design/src/shared/widgets/app_fade_expand_transition.dart';

void main() {
  const testItems = [
    AppDropdownItem<String>(
      value: 'item1',
      label: 'Item Alpha',
      leading: Icon(Icons.star, key: ValueKey('icon_item1')),
    ),
    AppDropdownItem<String>(
      value: 'item2',
      label: 'Item Beta',
      leading: Icon(Icons.favorite, key: ValueKey('icon_item2')),
    ),
    AppDropdownItem<String>(value: 'item3', label: 'Item Gamma'),
  ];

  Widget buildDropdownApp({
    String? selectedValue,
    ValueChanged<String>? onSelected,
    double menuSpacing = 4.0,
    double menuBorderRadius = 3.0,
    bool disableAnimations = false,
    Widget Function(BuildContext, VoidCallback, bool)? triggerBuilder,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Stack(
            children: [
              Positioned(
                left: 100,
                top: 150,
                width: 200,
                child: AppAnchoredDropdown<String>(
                  items: testItems,
                  value: selectedValue,
                  onSelected: onSelected,
                  menuSpacing: menuSpacing,
                  menuBorderRadius: menuBorderRadius,
                  triggerBuilder: triggerBuilder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  group('AppAnchoredDropdown widget tests', () {
    testWidgets('opens dropdown menu on trigger tap', (tester) async {
      await tester.pumpWidget(buildDropdownApp());
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      expect(find.byKey(triggerKey), findsOneWidget);
      expect(find.byKey(menuKey), findsNothing);

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(menuKey), findsOneWidget);
      expect(find.text('Item Alpha'), findsOneWidget);
      expect(find.text('Item Beta'), findsOneWidget);
      expect(find.text('Item Gamma'), findsOneWidget);
      expect(find.byKey(const ValueKey('icon_item1')), findsOneWidget);
    });

    testWidgets('in-place alignment matches left edge, top offset, and width', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp(menuSpacing: 4.0));
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      final triggerRectBeforeOpen = tester.getRect(find.byKey(triggerKey));
      expect(triggerRectBeforeOpen.left, equals(100.0));
      expect(triggerRectBeforeOpen.width, equals(200.0));

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final triggerRect = tester.getRect(find.byKey(triggerKey));
      final menuRect = tester.getRect(find.byKey(menuKey));

      expect(menuRect.left, closeTo(triggerRect.left, 0.5));
      expect(menuRect.top, closeTo(triggerRect.bottom + 4.0, 0.5));
      expect(menuRect.width, closeTo(triggerRect.width, 0.5));
    });

    testWidgets('menu width never expands beyond a narrow trigger', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppAnchoredDropdown<String>(
                    items: const [
                      AppDropdownItem<String>(
                        value: 'long',
                        label: 'A label that is much wider than the trigger',
                      ),
                    ],
                    triggerBuilder: (context, toggle, isOpen) => SizedBox(
                      width: 96,
                      child: FilledButton(
                        onPressed: toggle,
                        child: const Text('Open'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final triggerRect = tester.getRect(find.byKey(triggerKey));
      final menuRect = tester.getRect(find.byKey(menuKey));
      expect(triggerRect.width, closeTo(96.0, 0.5));
      expect(menuRect.width, closeTo(triggerRect.width, 0.5));
      expect(menuRect.right, closeTo(triggerRect.right, 0.5));
    });

    testWidgets('selection callback passes generic value and closes menu', (
      tester,
    ) async {
      String? selected;
      await tester.pumpWidget(
        buildDropdownApp(
          selectedValue: 'item1',
          onSelected: (val) => selected = val,
        ),
      );
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byIcon(Icons.check), findsOneWidget);
      final transition = tester.state<AppFadeExpandTransitionState>(
        find.byKey(const ValueKey('app_anchored_dropdown_transition')),
      );
      expect(transition.currentHeightFactor, closeTo(1.0, 0.001));

      await tester.tap(find.text('Item Beta'));
      expect(selected, equals('item2'));

      await tester.pump();
      expect(find.byKey(menuKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(menuKey), findsNothing);
    });

    testWidgets('outside click triggers close animation and dismisses', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp());
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(menuKey), findsOneWidget);

      await tester.tapAt(const Offset(20, 20));
      await tester.pump();

      expect(find.byKey(menuKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(menuKey), findsNothing);
    });

    testWidgets('Escape key closes dropdown through same animation', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp());
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(menuKey), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();

      expect(find.byKey(menuKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(menuKey), findsNothing);
    });

    testWidgets('reduced motion snaps open and close immediately', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp(disableAnimations: true));
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();

      expect(find.byKey(menuKey), findsOneWidget);

      await tester.tapAt(const Offset(20, 20));
      await tester.pump();

      expect(find.byKey(menuKey), findsNothing);
    });

    testWidgets('menu surface respects micro border radius default 3dp', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp(menuBorderRadius: 3.0));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('app_anchored_dropdown_trigger')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final Material material = tester.widget<Material>(
        find.byKey(const ValueKey('app_anchored_dropdown_menu')),
      );
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, equals(BorderRadius.circular(3.0)));
    });
  });

  group('AppFadeExpandTransition widget tests', () {
    testWidgets('does not animate scale from 0 and expands downward', (
      tester,
    ) async {
      final transitionKey = GlobalKey<AppFadeExpandTransitionState>();
      bool visible = false;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => visible = !visible),
                      child: const Text('Toggle'),
                    ),
                    AppFadeExpandTransition(
                      key: transitionKey,
                      visible: visible,
                      duration: const Duration(milliseconds: 200),
                      reverseDuration: const Duration(milliseconds: 180),
                      child: const SizedBox(
                        key: ValueKey('test_child'),
                        width: 200,
                        height: 100,
                        child: Text('Content'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(transitionKey),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
      expect(transitionKey.currentState!.currentHeightFactor, equals(0.0));

      await tester.tap(find.text('Toggle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(transitionKey.currentState!.currentHeightFactor, greaterThan(0.0));
      expect(transitionKey.currentState!.currentOpacity, greaterThan(0.0));
      expect(
        find.descendant(
          of: find.byKey(transitionKey),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(transitionKey.currentState!.currentHeightFactor, equals(1.0));
      expect(transitionKey.currentState!.currentOpacity, equals(1.0));
    });

    testWidgets(
      'on collapse retains observable fade-out then collapses height',
      (tester) async {
        final transitionKey = GlobalKey<AppFadeExpandTransitionState>();
        bool visible = true;

        await tester.pumpWidget(
          MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        onPressed: () => setState(() => visible = !visible),
                        child: const Text('Toggle'),
                      ),
                      AppFadeExpandTransition(
                        key: transitionKey,
                        visible: visible,
                        duration: const Duration(milliseconds: 200),
                        reverseDuration: const Duration(milliseconds: 200),
                        child: const SizedBox(
                          width: 200,
                          height: 100,
                          child: Text('Content'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(transitionKey.currentState!.currentHeightFactor, equals(1.0));
        expect(transitionKey.currentState!.currentOpacity, equals(1.0));

        await tester.tap(find.text('Toggle'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));

        expect(transitionKey.currentState!.currentHeightFactor, equals(1.0));
        expect(transitionKey.currentState!.currentOpacity, lessThan(1.0));

        await tester.pump(const Duration(milliseconds: 100));
        expect(transitionKey.currentState!.currentHeightFactor, lessThan(1.0));

        await tester.pump(const Duration(milliseconds: 100));
        expect(transitionKey.currentState!.currentHeightFactor, equals(0.0));
        expect(transitionKey.currentState!.currentOpacity, equals(0.0));
      },
    );

    testWidgets('respects reduced motion by jumping directly to final state', (
      tester,
    ) async {
      final transitionKey = GlobalKey<AppFadeExpandTransitionState>();
      bool visible = false;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        onPressed: () => setState(() => visible = !visible),
                        child: const Text('Toggle'),
                      ),
                      AppFadeExpandTransition(
                        key: transitionKey,
                        visible: visible,
                        child: const Text('Content'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Content'), findsNothing);

      await tester.tap(find.text('Toggle'));
      await tester.pump();

      expect(find.text('Content'), findsOneWidget);

      await tester.tap(find.text('Toggle'));
      await tester.pump();

      expect(find.text('Content'), findsNothing);
    });
  });
}
