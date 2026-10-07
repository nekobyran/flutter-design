import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/src/shared/widgets/app_anchored_dropdown.dart';
import 'package:flutter_design/src/shared/widgets/app_fade_expand_transition.dart';
import 'package:flutter_test/flutter_test.dart';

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

    for (var index = 0; index < 3; index++) {
      final selectedValue = testItems[index].value;
      testWidgets(
        'selected item at index $index matches trigger position and size exactly on screen',
        (tester) async {
          await tester.pumpWidget(
            buildDropdownApp(selectedValue: selectedValue),
          );
          await tester.pumpAndSettle();

          const triggerKey = ValueKey('app_anchored_dropdown_trigger');
          const menuKey = ValueKey('app_anchored_dropdown_menu');
          final selectedItemKey = ValueKey(
            'app_anchored_dropdown_item_$selectedValue',
          );

          final triggerRect = tester.getRect(find.byKey(triggerKey));
          expect(triggerRect.left, equals(100.0));
          expect(triggerRect.top, equals(150.0));
          expect(triggerRect.width, equals(200.0));

          await tester.tap(find.byKey(triggerKey));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));

          expect(find.byKey(menuKey), findsOneWidget);
          final selectedItemRect = tester.getRect(find.byKey(selectedItemKey));
          final menuRect = tester.getRect(find.byKey(menuKey));

          // Menu width equals trigger width
          expect(menuRect.left, closeTo(triggerRect.left, 0.5));
          expect(menuRect.width, closeTo(triggerRect.width, 0.5));

          // Target menu top equals triggerTop - (4 + index * rowHeight)
          final expectedRowHeight = triggerRect.height;
          final expectedMenuTop =
              triggerRect.top - (4.0 + index * expectedRowHeight);
          expect(menuRect.top, closeTo(expectedMenuTop, 0.5));

          // Selected item on screen matches trigger card position and size exactly
          expect(selectedItemRect.left, closeTo(triggerRect.left, 0.5));
          expect(selectedItemRect.top, closeTo(triggerRect.top, 0.5));
          expect(selectedItemRect.width, closeTo(triggerRect.width, 0.5));
          expect(selectedItemRect.height, closeTo(triggerRect.height, 0.5));
        },
      );
    }

    testWidgets(
      'selected item keeps its trigger screen rect across morph frames',
      (tester) async {
        await tester.pumpWidget(buildDropdownApp(selectedValue: 'item2'));
        await tester.pumpAndSettle();

        const triggerKey = ValueKey('app_anchored_dropdown_trigger');
        final selectedItemKey = const ValueKey(
          'app_anchored_dropdown_item_item2',
        );
        final triggerRect = tester.getRect(find.byKey(triggerKey));

        await tester.tap(find.byKey(triggerKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final midMorphRect = tester.getRect(find.byKey(selectedItemKey));
        expect(midMorphRect.left, closeTo(triggerRect.left, 0.5));
        expect(midMorphRect.top, closeTo(triggerRect.top, 0.5));
        expect(midMorphRect.width, closeTo(triggerRect.width, 0.5));
        expect(midMorphRect.height, closeTo(triggerRect.height, 0.5));

        await tester.pump(const Duration(milliseconds: 150));

        final finalRect = tester.getRect(find.byKey(selectedItemKey));
        expect(finalRect, equals(midMorphRect));
      },
    );

    testWidgets(
      'last item opens without clipping and keeps the trigger screen rect near the bottom edge',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 520,
                    width: 200,
                    child: AppAnchoredDropdown<String>(
                      items: testItems,
                      value: 'item3',
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        const triggerKey = ValueKey('app_anchored_dropdown_trigger');
        const menuKey = ValueKey('app_anchored_dropdown_menu');
        final selectedItemKey = const ValueKey(
          'app_anchored_dropdown_item_item3',
        );
        final triggerRect = tester.getRect(find.byKey(triggerKey));

        await tester.tap(find.byKey(triggerKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final menuRect = tester.getRect(find.byKey(menuKey));
        final selectedItemRect = tester.getRect(find.byKey(selectedItemKey));
        expect(menuRect.bottom, lessThanOrEqualTo(600.0));
        expect(selectedItemRect.left, closeTo(triggerRect.left, 0.5));
        expect(selectedItemRect.top, closeTo(triggerRect.top, 0.5));
        expect(selectedItemRect.width, closeTo(triggerRect.width, 0.5));
        expect(selectedItemRect.height, closeTo(triggerRect.height, 0.5));
      },
    );

    testWidgets(
      'close anchor does not jump when the parent updates value immediately',
      (tester) async {
        String selectedValue = 'item1';

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 100,
                    top: 150,
                    width: 200,
                    child: StatefulBuilder(
                      builder: (context, setState) {
                        return AppAnchoredDropdown<String>(
                          items: testItems,
                          value: selectedValue,
                          onSelected: (value) {
                            setState(() => selectedValue = value);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        const triggerKey = ValueKey('app_anchored_dropdown_trigger');
        final transitionKey = const ValueKey(
          'app_anchored_dropdown_transition',
        );

        await tester.tap(find.byKey(triggerKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final transition = tester.state<AppCardMorphRevealTransitionState>(
          find.byKey(transitionKey),
        );
        final anchoredTween = transition.effectiveRectTween;
        final anchoredBegin = anchoredTween.begin;
        final anchoredEnd = anchoredTween.end;

        await tester.tap(find.text('Item Beta'));
        await tester.pump();

        final closingTween = transition.effectiveRectTween;
        expect(closingTween.begin, equals(anchoredBegin));
        expect(closingTween.end, equals(anchoredEnd));
        expect(selectedValue, equals('item2'));

        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.byKey(const ValueKey('app_anchored_dropdown_menu')),
          findsNothing,
        );
      },
    );

    testWidgets('menu expands upward above trigger when selected index > 0', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp(selectedValue: 'item2'));
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      const menuKey = ValueKey('app_anchored_dropdown_menu');

      final triggerRect = tester.getRect(find.byKey(triggerKey));

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final menuRect = tester.getRect(find.byKey(menuKey));
      // Menu top must be strictly above trigger top
      expect(menuRect.top, lessThan(triggerRect.top));

      // Item Alpha (index 0) must appear above the trigger card
      final itemAlphaRect = tester.getRect(
        find.byKey(const ValueKey('app_anchored_dropdown_item_item1')),
      );
      expect(itemAlphaRect.bottom, lessThanOrEqualTo(triggerRect.top + 0.5));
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
      final transition = tester.state<AppCardMorphRevealTransitionState>(
        find.byKey(const ValueKey('app_anchored_dropdown_transition')),
      );
      expect(transition.currentProgress, closeTo(1.0, 0.001));

      await tester.tap(find.text('Item Beta'));
      expect(selected, equals('item2'));

      // Visible collapsing frame preserved immediately after close action
      await tester.pump();
      expect(find.byKey(menuKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(menuKey), findsNothing);
    });

    testWidgets(
      'outside click triggers close animation and dismisses preserving visible frame',
      (tester) async {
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

        // Visible collapsing frame retained
        expect(find.byKey(menuKey), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byKey(menuKey), findsNothing);
      },
    );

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

      // Visible collapsing frame retained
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

    testWidgets(
      'menu surface respects micro border radius default 3dp capped at 4dp throughout morph',
      (tester) async {
        await tester.pumpWidget(buildDropdownApp(menuBorderRadius: 3.0));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('app_anchored_dropdown_trigger')),
        );
        await tester.pump();

        // Check mid-way during expand
        await tester.pump(const Duration(milliseconds: 100));
        final transition = tester.state<AppCardMorphRevealTransitionState>(
          find.byKey(const ValueKey('app_anchored_dropdown_transition')),
        );
        expect(
          transition.currentBorderRadius,
          equals(BorderRadius.circular(3.0)),
        );

        // Check fully expanded
        await tester.pump(const Duration(milliseconds: 150));
        final Material material = tester.widget<Material>(
          find.byKey(const ValueKey('app_anchored_dropdown_menu')),
        );
        final shape = material.shape! as RoundedRectangleBorder;
        expect(shape.borderRadius, equals(BorderRadius.circular(3.0)));
        expect(
          transition.currentBorderRadius,
          equals(BorderRadius.circular(3.0)),
        );
      },
    );

    testWidgets('border radius is capped at maximum 4dp', (tester) async {
      await tester.pumpWidget(buildDropdownApp(menuBorderRadius: 10.0));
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
      expect(shape.borderRadius, equals(BorderRadius.circular(4.0)));
    });

    testWidgets('trigger card keeps the same rect but stops painting while the '
        'morph card covers it', (tester) async {
      await tester.pumpWidget(buildDropdownApp(selectedValue: 'item1'));
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      final triggerRect = tester.getRect(find.byKey(triggerKey));

      Finder triggerFades() => find.descendant(
        of: find.byKey(triggerKey),
        matching: find.byType(Opacity),
      );

      expect(triggerFades(), findsNothing);

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(triggerFades(), findsOneWidget);
      expect(tester.widget<Opacity>(triggerFades()).opacity, equals(0.0));
      expect(tester.getRect(find.byKey(triggerKey)), equals(triggerRect));

      await tester.tapAt(const Offset(24, 24));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump();

      expect(triggerFades(), findsNothing);
    });

    testWidgets(
      'trigger card and menu surface share color, border, and radius',
      (tester) async {
        await tester.pumpWidget(buildDropdownApp(selectedValue: 'item1'));
        await tester.pumpAndSettle();

        const triggerKey = ValueKey('app_anchored_dropdown_trigger');
        const menuKey = ValueKey('app_anchored_dropdown_menu');

        final triggerMaterial = tester.widget<Material>(
          find
              .descendant(
                of: find.byKey(triggerKey),
                matching: find.byType(Material),
              )
              .first,
        );

        await tester.tap(find.byKey(triggerKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final menuMaterial = tester.widget<Material>(find.byKey(menuKey));
        final triggerShape = triggerMaterial.shape! as RoundedRectangleBorder;
        final menuShape = menuMaterial.shape! as RoundedRectangleBorder;

        expect(menuMaterial.color, equals(triggerMaterial.color));
        expect(menuMaterial.surfaceTintColor, equals(Colors.transparent));
        expect(menuShape.borderRadius, equals(triggerShape.borderRadius));
        expect(menuShape.side.color, equals(triggerShape.side.color));
        expect(menuShape.side.width, equals(triggerShape.side.width));
      },
    );

    testWidgets('selected row highlight ramps in with the morph progress', (
      tester,
    ) async {
      await tester.pumpWidget(buildDropdownApp(selectedValue: 'item1'));
      await tester.pumpAndSettle();

      const triggerKey = ValueKey('app_anchored_dropdown_trigger');
      final anchorRow = ValueKey('app_anchored_dropdown_item_item1');

      await tester.tap(find.byKey(triggerKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final midRowColor = tester.widget<Material>(find.byKey(anchorRow)).color!;
      final midCheckOpacity = tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byIcon(Icons.check),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(midRowColor.a, greaterThan(0.0));
      expect(midRowColor.a, lessThan(0.35));
      expect(midCheckOpacity, greaterThan(0.0));
      expect(midCheckOpacity, lessThan(1.0));

      await tester.pump(const Duration(milliseconds: 200));

      final openRowColor = tester
          .widget<Material>(find.byKey(anchorRow))
          .color!;
      final openCheckOpacity = tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byIcon(Icons.check),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(openRowColor.a, closeTo(0.35, 0.001));
      expect(openCheckOpacity, equals(1.0));
    });
  });

  group('AppStaggeredFadeReveal tests', () {
    test('stagger opacity mathematical order: closest items appear first', () {
      const itemCount = 5;
      const anchorIndex = 1;

      // Progress 0: selected item is 1.0, all other items are 0.0
      expect(
        AppStaggeredFadeReveal.computeOpacity(
          progress: 0.0,
          index: anchorIndex,
          anchorIndex: anchorIndex,
          itemCount: itemCount,
        ),
        equals(1.0),
      );
      for (var i = 0; i < itemCount; i++) {
        if (i != anchorIndex) {
          expect(
            AppStaggeredFadeReveal.computeOpacity(
              progress: 0.0,
              index: i,
              anchorIndex: anchorIndex,
              itemCount: itemCount,
            ),
            equals(0.0),
          );
        }
      }

      // Intermediate progress: items closer to anchorIndex have higher or equal opacity
      const intermediateProgress = 0.25;
      final opacityAnchor = AppStaggeredFadeReveal.computeOpacity(
        progress: intermediateProgress,
        index: 1,
        anchorIndex: anchorIndex,
        itemCount: itemCount,
      );
      final opacityDist1A = AppStaggeredFadeReveal.computeOpacity(
        progress: intermediateProgress,
        index: 0,
        anchorIndex: anchorIndex,
        itemCount: itemCount,
      );
      final opacityDist1B = AppStaggeredFadeReveal.computeOpacity(
        progress: intermediateProgress,
        index: 2,
        anchorIndex: anchorIndex,
        itemCount: itemCount,
      );
      final opacityDist2 = AppStaggeredFadeReveal.computeOpacity(
        progress: intermediateProgress,
        index: 3,
        anchorIndex: anchorIndex,
        itemCount: itemCount,
      );
      final opacityDist3 = AppStaggeredFadeReveal.computeOpacity(
        progress: intermediateProgress,
        index: 4,
        anchorIndex: anchorIndex,
        itemCount: itemCount,
      );

      expect(opacityAnchor, equals(1.0));
      expect(opacityDist1A, equals(opacityDist1B));
      expect(opacityDist1A, greaterThan(0.0));
      expect(opacityDist1A, greaterThanOrEqualTo(opacityDist2));
      expect(opacityDist2, greaterThanOrEqualTo(opacityDist3));

      // Progress 1: all items are 1.0
      for (var i = 0; i < itemCount; i++) {
        expect(
          AppStaggeredFadeReveal.computeOpacity(
            progress: 1.0,
            index: i,
            anchorIndex: anchorIndex,
            itemCount: itemCount,
          ),
          equals(1.0),
        );
      }
    });

    testWidgets(
      'AppStaggeredFadeReveal renders items with staggered opacities',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppStaggeredFadeReveal(
                progress: 0.0,
                itemCount: 3,
                anchorIndex: 1,
                itemBuilder: (context, index, opacity) => SizedBox(
                  key: ValueKey('item_$index'),
                  height: 40,
                  child: Text('Item $index'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final opacities0 = tester
            .widgetList<Opacity>(find.byType(Opacity))
            .toList();
        expect(opacities0[0].opacity, equals(0.0));
        expect(opacities0[1].opacity, equals(1.0)); // anchor
        expect(opacities0[2].opacity, equals(0.0));

        final passiveItems = tester
            .widgetList<IgnorePointer>(find.byType(IgnorePointer))
            .where((widget) => widget.ignoring)
            .toList();
        expect(passiveItems, hasLength(2));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AppStaggeredFadeReveal(
                progress: 1.0,
                itemCount: 3,
                anchorIndex: 1,
                itemBuilder: (context, index, opacity) => SizedBox(
                  key: ValueKey('item_$index'),
                  height: 40,
                  child: Text('Item $index'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final opacities1 = tester
            .widgetList<Opacity>(find.byType(Opacity))
            .toList();
        expect(opacities1[0].opacity, equals(1.0));
        expect(opacities1[1].opacity, equals(1.0));
        expect(opacities1[2].opacity, equals(1.0));
      },
    );

    testWidgets('fully transparent items do not receive taps', (tester) async {
      var visibleTaps = 0;
      var hiddenTaps = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppStaggeredFadeReveal(
              progress: 0.0,
              itemCount: 2,
              anchorIndex: 0,
              itemBuilder: (context, index, opacity) => GestureDetector(
                key: ValueKey('interactive_item_$index'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (index == 0) {
                    visibleTaps++;
                  } else {
                    hiddenTaps++;
                  }
                },
                child: SizedBox(height: 40, child: Text('Item $index')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('interactive_item_1')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(hiddenTaps, equals(0));

      await tester.tap(find.byKey(const ValueKey('interactive_item_0')));
      await tester.pump();
      expect(visibleTaps, equals(1));
    });
  });

  group('AppCardMorphRevealTransition widget tests', () {
    testWidgets('morphs Rect from begin to end and exposes state properties', (
      tester,
    ) async {
      final transitionKey = GlobalKey<AppCardMorphRevealTransitionState>();
      bool visible = false;

      const beginRect = Rect.fromLTWH(100, 150, 200, 40);
      const endRect = Rect.fromLTWH(100, 100, 200, 140);

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Stack(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => visible = !visible),
                      child: const Text('Toggle'),
                    ),
                    AppCardMorphRevealTransition(
                      key: transitionKey,
                      surfaceKey: const ValueKey('morph_surface'),
                      visible: visible,
                      rectTween: RectTween(begin: beginRect, end: endRect),
                      borderRadius: 3.0,
                      duration: const Duration(milliseconds: 200),
                      reverseDuration: const Duration(milliseconds: 180),
                      child: const SizedBox(
                        width: 200,
                        height: 140,
                        child: Text('Card Content'),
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

      expect(find.text('Card Content'), findsNothing);

      await tester.tap(find.text('Toggle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final state = transitionKey.currentState!;
      expect(state.currentProgress, greaterThan(0.0));
      expect(state.currentProgress, lessThan(1.0));
      expect(state.currentBorderRadius, equals(BorderRadius.circular(3.0)));

      final currentRect = state.currentRect;
      expect(currentRect.left, equals(100.0));
      expect(currentRect.width, equals(200.0));
      expect(currentRect.top, lessThan(150.0));
      expect(currentRect.height, greaterThan(40.0));

      await tester.pump(const Duration(milliseconds: 150));
      expect(state.currentProgress, equals(1.0));
      expect(state.currentRect, equals(endRect));

      // Test reverse close maintains visible frame
      await tester.tap(find.text('Toggle'));
      await tester.pump();
      expect(find.byKey(const ValueKey('morph_surface')), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('morph_surface')), findsNothing);
    });

    testWidgets('respects reduced motion by jumping directly to final state', (
      tester,
    ) async {
      final transitionKey = GlobalKey<AppCardMorphRevealTransitionState>();
      bool visible = false;

      const beginRect = Rect.fromLTWH(0, 0, 100, 40);
      const endRect = Rect.fromLTWH(0, 0, 100, 120);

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
                      AppCardMorphRevealTransition(
                        key: transitionKey,
                        surfaceKey: const ValueKey('morph_surface'),
                        visible: visible,
                        rectTween: RectTween(begin: beginRect, end: endRect),
                        child: const Text('Card Content'),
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

      expect(find.text('Card Content'), findsNothing);

      await tester.tap(find.text('Toggle'));
      await tester.pump();

      expect(find.text('Card Content'), findsOneWidget);
      expect(transitionKey.currentState!.currentRect, equals(endRect));

      await tester.tap(find.text('Toggle'));
      await tester.pump();

      expect(find.text('Card Content'), findsNothing);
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
