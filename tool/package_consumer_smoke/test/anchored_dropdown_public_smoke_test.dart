import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'public anchored dropdown stays aligned with the trigger and fades out on close',
    (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 120, top: 160),
                child: SizedBox(
                  width: 180,
                  child: AppAnchoredDropdown<String>(
                    value: 'alpha',
                    onSelected: (value) => selected = value,
                    triggerKey: const ValueKey('public-dropdown-trigger'),
                    menuKey: const ValueKey('public-dropdown-menu'),
                    items: const [
                      AppDropdownItem<String>(value: 'alpha', label: 'Alpha'),
                      AppDropdownItem<String>(value: 'beta', label: 'Beta'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final trigger = find.byKey(const ValueKey('public-dropdown-trigger'));
      final menu = find.byKey(const ValueKey('public-dropdown-menu'));
      final triggerRect = tester.getRect(trigger);

      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final menuRect = tester.getRect(menu);
      expect(menuRect.left, closeTo(triggerRect.left, 0.5));
      expect(menuRect.width, closeTo(triggerRect.width, 0.5));
      expect(menuRect.top, closeTo(triggerRect.bottom + 4, 0.5));

      final material = tester.widget<Material>(menu);
      final shape = material.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(3));

      await tester.tap(find.text('Beta'));
      await tester.pump();
      expect(menu, findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      expect(menu, findsNothing);
      expect(selected, 'beta');
    },
  );
}
