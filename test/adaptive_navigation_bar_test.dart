import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_navigation_bar.dart';

void main() {
  testWidgets('rail search action is centered 56dp with a 28dp search glyph', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AppAdaptiveNavigationBar(
          destinations: const [
            AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
            AppDestination('控件', Icons.widgets_outlined, Icons.widgets_rounded),
          ],
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('app-navigation-search'));
    expect(search, findsOneWidget);
    expect(tester.getSize(search), const Size(56, 56));
    final icon = tester.widget<Icon>(
      find.descendant(of: search, matching: find.byIcon(Icons.search_rounded)),
    );
    expect(icon.size, 28);
    expect(find.byType(VerticalDivider), findsNothing);
  });
}
