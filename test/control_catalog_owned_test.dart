import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'package:flutter_design/src/pages/catalog/control_test_page.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_action_menu.dart';

void main() {
  Future<void> pumpCatalog(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ControlCatalogPage()));
    await tester.pumpAndSettle();
  }

  testWidgets('owned control card is highlighted and opens its test page', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));

    final ownedCard = find.byKey(
      const ValueKey('control-card-app-action-menu'),
    );
    await tester.scrollUntilVisible(
      ownedCard,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: ownedCard,
        matching: find.byKey(const ValueKey('owned-control-badge')),
      ),
      findsOneWidget,
    );

    await tester.tap(ownedCard);
    await tester.pumpAndSettle();
    expect(find.byType(ControlTestPage), findsOneWidget);
    expect(find.text('AppAdaptiveActionMenu'), findsWidgets);
    expect(find.text('自有'), findsOneWidget);
  });

  testWidgets('action submenu stays vertically anchored to its parent row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final definition = controlCatalog.singleWhere(
      (item) => item.id == 'app-action-menu',
    );
    await tester.pumpWidget(
      MaterialApp(home: ControlTestPage(definition: definition)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('打开自有菜单'));
    await tester.pumpAndSettle();

    final parent = find.byKey(const ValueKey('catalog-action-submenu'));
    expect(parent, findsOneWidget);
    final metrics = AppActionMenuMetrics.resolve(tester.element(parent));
    final parentTop = tester.getTopLeft(parent).dy;

    await tester.tap(parent);
    await tester.pumpAndSettle();

    final firstChild = find.byKey(const ValueKey('catalog-action-submenu-png'));
    expect(firstChild, findsOneWidget);
    final childTop = tester.getTopLeft(firstChild).dy;
    expect(
      (childTop - parentTop).abs(),
      lessThanOrEqualTo(metrics.verticalPadding + 1),
    );
    expect(AppActionMenuMetrics.submenuFlushOffset, Offset.zero);
  });

  testWidgets('self-drawn file picker is listed as an owned control', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));

    final filePickerCard = find.byKey(
      const ValueKey('control-card-file-picker'),
    );
    await tester.scrollUntilVisible(
      filePickerCard,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(filePickerCard, findsOneWidget);
    expect(
      find.descendant(
        of: filePickerCard,
        matching: find.byKey(const ValueKey('owned-control-badge')),
      ),
      findsOneWidget,
    );

    await tester.tap(filePickerCard);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-file-picker-button')),
      findsOneWidget,
    );
    expect(find.textContaining('不调用系统文件选择器'), findsOneWidget);
    expect(find.text('自有'), findsOneWidget);
  });

  testWidgets('more ways to open is exposed as an owned custom chooser', (
    tester,
  ) async {
    await pumpCatalog(tester, const Size(430, 900));
    final card = find.byKey(const ValueKey('control-card-app-more-ways-open'));
    await tester.scrollUntilVisible(
      card,
      420,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(card, findsOneWidget);
    expect(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('owned-control-badge')),
      ),
      findsOneWidget,
    );
  });
}
