import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets(
    'wavy progress and liquid glass navigation are public package APIs',
    (tester) async {
      var selected = 0;
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => AppLiquidGlassPage(
              body: const SizedBox(
                width: 280,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppWavyProgressIndicator.linear(value: .58),
                    SizedBox(height: 24),
                    AppWavyProgressIndicator.circular(value: .58),
                  ],
                ),
              ),
              bottomNavigationBar: AppLiquidGlassBottomBar(
                destinations: const [
                  AppDestination('首页', Icons.home_outlined, Icons.home_rounded),
                  AppDestination(
                    '设置',
                    Icons.settings_outlined,
                    Icons.settings_rounded,
                  ),
                ],
                selectedIndex: selected,
                onDestinationSelected: (value) {
                  setState(() => selected = value);
                },
              ),
            ),
          ),
        ),
      );

      expect(
        find.byKey(const ValueKey('app-wavy-linear-progress')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('app-wavy-circular-progress')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('app-liquid-glass-bottom-bar')),
        findsOneWidget,
      );

      await tester.tap(find.bySemanticsLabel('设置'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(selected, 1);
      semantics.dispose();
    },
  );
}
