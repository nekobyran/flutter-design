import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';
import 'support/showcase/glass_prewarm.dart';
import 'support/showcase/motion_showcase.dart';
import 'package:flutter_design/src/theme/app_page_transitions.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  setUpAll(prewarmShowcaseGlassForWidgetTests);

  testWidgets('escape pops a pushed single-scroll page in one step', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
    await tester.pumpWidget(const FlutterDesignShowcaseApp());
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(
          body: SingleChildScrollView(
            key: PageStorageKey('escape-test-scroll-page'),
            child: SizedBox(height: 1200),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const PageStorageKey('escape-test-scroll-page')),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.byType(ControlCatalogPage), findsOneWidget);
    expect(
      find.byKey(const PageStorageKey('escape-test-scroll-page')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('independent page push and pop keep shared-axis geometry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        home: const Scaffold(body: MotionShowcase()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-independent-page')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    final detail = find.byKey(
      const ValueKey('independent-motion-detail-page'),
      skipOffstage: false,
    );
    final oldPage = find.byKey(
      const ValueKey('open-independent-page'),
      skipOffstage: false,
    );
    expect(detail, findsOneWidget);
    expect(
      find.byKey(
        const ValueKey('independent-page-surface-underlay'),
        skipOffstage: false,
      ),
      findsWidgets,
    );

    final incomingSlide = tester.widget<AppPixelSnappedSlideTransition>(
      find
          .ancestor(
            of: detail,
            matching: find.byKey(
              const ValueKey('independent-page-incoming-cover'),
              skipOffstage: false,
            ),
          )
          .first,
    );
    final outgoingSlide = tester.widget<AppPixelSnappedSlideTransition>(
      find
          .ancestor(
            of: oldPage,
            matching: find.byKey(
              const ValueKey('independent-page-outgoing-slide'),
              skipOffstage: false,
            ),
          )
          .first,
    );
    expect(incomingSlide.position.value.dx, inExclusiveRange(0.0, 0.16));
    expect(outgoingSlide.position.value.dx, inExclusiveRange(-0.16, 0.0));

    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('返回'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 48));

    final returningForegroundSlide = tester
        .widget<AppPixelSnappedSlideTransition>(
          find
              .ancestor(
                of: detail,
                matching: find.byKey(
                  const ValueKey('independent-page-incoming-cover'),
                  skipOffstage: false,
                ),
              )
              .first,
        );
    final returningBackgroundSlide = tester
        .widget<AppPixelSnappedSlideTransition>(
          find
              .ancestor(
                of: oldPage,
                matching: find.byKey(
                  const ValueKey('independent-page-outgoing-slide'),
                  skipOffstage: false,
                ),
              )
              .first,
        );
    expect(returningForegroundSlide.position.value.dx, greaterThan(0.07));
    expect(returningBackgroundSlide.position.value.dx, lessThan(-0.07));

    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('independent page fade gap keeps an opaque route surface', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        color: Colors.black,
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ).copyWith(scaffoldBackgroundColor: Colors.white),
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Builder(
            builder: (context) => Align(
              alignment: Alignment.bottomRight,
              child: FilledButton(
                key: const ValueKey('open-white-route'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(
                      backgroundColor: Colors.white,
                      body: SizedBox.expand(
                        key: ValueKey('white-detail-route'),
                      ),
                    ),
                  ),
                ),
                child: const Text('打开白页'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-white-route')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    final detail = find.byKey(
      const ValueKey('white-detail-route'),
      skipOffstage: false,
    );
    final oldPage = find.byKey(
      const ValueKey('open-white-route'),
      skipOffstage: false,
    );
    final incomingFade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: detail,
            matching: find.byKey(
              const ValueKey('independent-page-incoming-fade'),
              skipOffstage: false,
            ),
          )
          .first,
    );
    final outgoingFade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: oldPage,
            matching: find.byKey(
              const ValueKey('independent-page-old-fade'),
              skipOffstage: false,
            ),
          )
          .first,
    );
    expect(incomingFade.opacity.value, greaterThan(0.70));
    expect(outgoingFade.opacity.value, inInclusiveRange(0.08, 0.16));
    expect(
      incomingFade.opacity.value + outgoingFade.opacity.value,
      greaterThan(0.80),
    );

    final underlays = find.byKey(
      const ValueKey('independent-page-surface-underlay'),
      skipOffstage: false,
    );
    expect(underlays, findsWidgets);
    final surfaceBoxes = tester.widgetList<ColoredBox>(
      find.descendant(of: underlays, matching: find.byType(ColoredBox)),
    );
    expect(surfaceBoxes, isNotEmpty);
    for (final box in surfaceBoxes) {
      expect(box.color.a, 1.0);
      expect(box.color, Colors.white);
    }
    expect(tester.takeException(), isNull);
  });
}
