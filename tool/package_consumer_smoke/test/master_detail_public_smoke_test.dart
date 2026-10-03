import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('master-detail motion and ratio handle are public package APIs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var ratio = 0.30;
    late StateSetter refresh;
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: StatefulBuilder(
          builder: (context, setState) {
            refresh = setState;
            return Scaffold(
              body: Row(
                children: [
                  SizedBox(width: ratio * 800, child: const Text('master')),
                  AppVerticalSplitRatioHandle(
                    ratio: ratio,
                    availableExtent: 800,
                    onRatioChanged: (value) {
                      ratio = value;
                      refresh(() {});
                    },
                  ),
                  const Expanded(child: Text('detail slot')),
                ],
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppVerticalSplitRatioHandle), findsOneWidget);

    navigatorKey.currentState!.push<void>(
      AppMasterDetailPageRoute<void>(
        settings: const RouteSettings(name: 'consumer-master-detail'),
        pageBuilder: (context, animation, secondaryAnimation) => Scaffold(
          backgroundColor: Colors.transparent,
          body: Material(
            color: Theme.of(context).colorScheme.surface,
            child: const Center(child: Text('consumer detail')),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));

    final fade = find.byKey(
      const ValueKey('app-master-detail-route-surface-fade'),
      skipOffstage: false,
    );
    final slide = find.byKey(
      const ValueKey('app-master-detail-route-translate'),
      skipOffstage: false,
    );
    expect(fade, findsOneWidget);
    expect(slide, findsOneWidget);
    expect(
      tester.widget<FadeTransition>(fade).opacity.value,
      inExclusiveRange(0, 1),
    );
    expect(
      tester.widget<Transform>(slide).transform.getTranslation().x,
      greaterThan(0),
    );

    await tester.pumpAndSettle();
    expect(find.text('consumer detail'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
