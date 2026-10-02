import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets('wavy indicators expose linear and circular package surfaces', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 280,
            child: Column(
              children: [
                AppWavyProgressIndicator.linear(
                  value: .64,
                  semanticsLabel: '线性波浪进度',
                ),
                AppWavyProgressIndicator.circular(
                  value: .64,
                  semanticsLabel: '圆形波浪进度',
                ),
              ],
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
    expect(find.bySemanticsLabel('线性波浪进度'), findsOneWidget);
    expect(find.bySemanticsLabel('圆形波浪进度'), findsOneWidget);

    final linear = tester.getSemantics(find.bySemanticsLabel('线性波浪进度'));
    final circular = tester.getSemantics(find.bySemanticsLabel('圆形波浪进度'));
    expect(linear.value, '64%');
    expect(circular.value, '64%');
  });

  testWidgets('indeterminate wavy motion stops when animations are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SizedBox(
              width: 280,
              child: AppWavyProgressIndicator.linear(semanticsLabel: '加载中'),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 2));

    expect(find.bySemanticsLabel('加载中'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('linear wavy progress paints in RTL without changing API state', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            width: 280,
            child: AppWavyProgressIndicator.linear(value: .4),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('app-wavy-linear-progress')),
      findsOneWidget,
    );
  });
}
