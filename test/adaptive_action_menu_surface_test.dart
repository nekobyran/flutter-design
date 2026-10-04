import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  Widget buildMenu({bool disableAnimations = false}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Center(
            child: AppAdaptiveActionMenu(
              entries: [
                AppActionMenuItem(
                  label: '打开',
                  icon: Icons.folder_open_rounded,
                  onPressed: () {},
                ),
                AppActionSubmenu(
                  label: '导出为',
                  icon: Icons.ios_share_rounded,
                  entries: [
                    AppActionMenuItem(
                      label: 'PNG',
                      icon: Icons.image_outlined,
                      onPressed: () {},
                    ),
                  ],
                ),
              ],
              builder: (context, showMenu) =>
                  FilledButton(onPressed: showMenu, child: const Text('打开菜单')),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('uses Material surface hierarchy and tint', (tester) async {
    await tester.pumpWidget(buildMenu());
    await tester.pumpAndSettle();

    final anchor = tester.widget<MenuAnchor>(find.byType(MenuAnchor));
    final scheme = Theme.of(
      tester.element(find.byType(MenuAnchor)),
    ).colorScheme;
    final style = anchor.style!;

    expect(
      style.backgroundColor?.resolve(<WidgetState>{}),
      scheme.surfaceContainerHigh,
    );
    expect(
      style.surfaceTintColor?.resolve(<WidgetState>{}),
      scheme.surfaceTint,
    );
    expect(style.elevation?.resolve(<WidgetState>{}), 6);
    expect(style.side?.resolve(<WidgetState>{}), isNotNull);
  });

  testWidgets('reduced motion disables MenuAnchor animation', (tester) async {
    await tester.pumpWidget(buildMenu(disableAnimations: true));
    await tester.pumpAndSettle();

    final anchor = tester.widget<MenuAnchor>(find.byType(MenuAnchor));
    expect(anchor.animated, isFalse);
  });
}
