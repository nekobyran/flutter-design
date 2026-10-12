import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/motion/app_motion.dart';
import 'package:flutter_design/src/shared/widgets/app_acrylic_material.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/app_sidebar_layout.dart';
import 'package:flutter_design/src/shared/widgets/app_sidebar_master_detail_layout.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

void main() {
  test('sidebar width stays viewport-adaptive and bounded', () {
    expect(AppSidebarLayout.resolveSidebarWidth(600), 220);
    expect(AppSidebarLayout.resolveSidebarWidth(1000), 260);
    expect(AppSidebarLayout.resolveSidebarWidth(1528), closeTo(384, 0.01));
    expect(AppSidebarLayout.resolveSidebarWidth(2000), 384);
  });

  test('sidebar motion token is bounded and shares navigation timing', () {
    expect(AppMotionTokens.navigationSidebar.duration, appSidebarOpenDuration);
    expect(
      AppMotionTokens.navigationSidebar.reverseDuration,
      appSidebarCloseDuration,
    );

    for (final curve in <Curve>[
      AppMotionTokens.navigationSidebar.curve,
      AppMotionTokens.navigationSidebar.reverseCurve!,
    ]) {
      var previous = 0.0;
      for (var step = 0; step <= 100; step += 1) {
        final value = curve.transform(step / 100);
        expect(value, inInclusiveRange(0.0, 1.0));
        expect(value + 1e-9, greaterThanOrEqualTo(previous));
        previous = value;
      }
    }
  });

  testWidgets(
    'sidebar uses half-width parallax while content moves a full sidebar width and header stays anchored',
    (tester) async {
      var expanded = false;
      late StateSetter setHostState;

      await tester.binding.setSurfaceSize(const Size(800, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return AppSidebarLayout(
                  expanded: expanded,
                  sidebarWidth: 240,
                  header: const Row(
                    children: [
                      SizedBox(width: 8),
                      Icon(Icons.arrow_back_rounded, key: ValueKey('back')),
                      SizedBox(width: 12),
                      Text('标题', key: ValueKey('title')),
                    ],
                  ),
                  sidebar: const SizedBox.expand(
                    key: ValueKey('sidebar-child'),
                    child: Text('sidebar'),
                  ),
                  child: const SizedBox.expand(
                    key: ValueKey('content-child'),
                    child: Text('content'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final initialSidebar = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-child')),
      );
      final initialContent = tester.getTopLeft(
        find.byKey(const ValueKey('content-child')),
      );
      final initialBack = tester.getCenter(find.byKey(const ValueKey('back')));
      final initialTitle = tester.getCenter(
        find.byKey(const ValueKey('title')),
      );

      expect(initialSidebar.dx, closeTo(-120, 0.01));
      expect(initialContent.dx, closeTo(0, 0.01));

      setHostState(() => expanded = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      final midSidebar = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-child')),
      );
      final midContent = tester.getTopLeft(
        find.byKey(const ValueKey('content-child')),
      );
      expect(midSidebar.dx, greaterThan(initialSidebar.dx));
      expect(midSidebar.dx, lessThan(0));
      expect(midContent.dx, greaterThan(0));
      expect(midContent.dx, lessThan(240));
      expect(tester.getCenter(find.byKey(const ValueKey('back'))), initialBack);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        initialTitle,
      );

      await tester.pumpAndSettle();
      final openSidebar = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-child')),
      );
      final openContent = tester.getTopLeft(
        find.byKey(const ValueKey('content-child')),
      );
      expect(openSidebar.dx, closeTo(0, 0.01));
      expect(openContent.dx, closeTo(240, 0.01));
      expect(openSidebar.dx - initialSidebar.dx, closeTo(120, 0.01));
      expect(openContent.dx - initialContent.dx, closeTo(240, 0.01));
      expect(tester.getCenter(find.byKey(const ValueKey('back'))), initialBack);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        initialTitle,
      );

      setHostState(() => expanded = false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getCenter(find.byKey(const ValueKey('back'))), initialBack);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        initialTitle,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('sidebar-child'))).dx,
        closeTo(-120, 0.01),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('content-child'))).dx,
        closeTo(0, 0.01),
      );
    },
  );

  testWidgets(
    'sidebar can reverse mid-flight without crossing either endpoint',
    (tester) async {
      var expanded = false;
      late StateSetter setHostState;
      await tester.binding.setSurfaceSize(const Size(800, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return AppSidebarLayout(
                expanded: expanded,
                sidebarWidth: 240,
                header: const SizedBox.shrink(),
                sidebar: const SizedBox.expand(),
                child: const SizedBox.expand(
                  key: ValueKey('bounded-sidebar-content'),
                ),
              );
            },
          ),
        ),
      );
      await tester.pump();

      double x() => tester
          .widget<Transform>(
            find.byKey(const ValueKey('app-sidebar-content-motion-layer')),
          )
          .transform
          .getTranslation()
          .x;

      expect(x(), 0);
      setHostState(() => expanded = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final outward = x();
      expect(outward, inExclusiveRange(0, 240));

      setHostState(() => expanded = false);
      await tester.pump();
      var previous = x();
      for (var frame = 0; frame < 30; frame += 1) {
        await tester.pump(const Duration(milliseconds: 8));
        final current = x();
        expect(current, inInclusiveRange(0.0, previous + .001));
        previous = current;
      }
      await tester.pumpAndSettle();
      expect(x(), closeTo(0, .01));
    },
  );

  testWidgets(
    'context sidebar and its page content stay opaque under an active acrylic scope',
    (tester) async {
      final theme = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
        transparentWindow: true,
      );
      final scheme = theme.colorScheme;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) =>
              AppAcrylicMaterial(visible: true, child: child!),
          home: Scaffold(
            body: AppSidebarLayout(
              expanded: true,
              header: const SizedBox.shrink(),
              sidebar: const SizedBox.expand(),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // A context sidebar is content, not navigation: it keeps the opaque
      // semantic role while the window material is live, so the desktop never
      // shows through the sidebar or the page beside it.
      final sidebarPainter =
          tester
                  .widget<CustomPaint>(
                    find.byKey(const ValueKey('app-left-sidebar-custom-paint')),
                  )
                  .painter!
              as AppSidebarSurfacePainter;
      expect(sidebarPainter.color, scheme.surfaceContainerLow);
      expect(sidebarPainter.color.a, 1);

      final contentBox = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byKey(
                const ValueKey('app-sidebar-content-motion-layer'),
              ),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(contentBox.color, scheme.surface);
      expect(contentBox.color.a, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'sidebar master-detail keeps its context pane and detail opaque under acrylic',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final theme = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
        transparentWindow: true,
      );
      final scheme = theme.colorScheme;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) =>
              AppAcrylicMaterial(visible: true, child: child!),
          home: Scaffold(
            body: AppSidebarMasterDetailLayout(
              compactSidebarOpen: false,
              onCompactSidebarChanged: (_) {},
              sidebarKey: const ValueKey('context-sidebar-surface'),
              detailKey: const ValueKey('context-detail-surface'),
              sidebar: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final sidebar = tester.widget<Material>(
        find.byKey(const ValueKey('context-sidebar-surface')),
      );
      final detail = tester.widget<Material>(
        find.byKey(const ValueKey('context-detail-surface')),
      );
      expect(sidebar.color, scheme.surfaceContainerLow);
      expect(detail.color, scheme.surface);
      expect(sidebar.color!.a, 1);
      expect(detail.color!.a, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('sidebar surfaces still honor explicit color overrides', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSidebarLayout(
            expanded: true,
            sidebarColor: const Color(0xFF221100),
            contentColor: const Color(0xFF001122),
            header: const SizedBox.shrink(),
            sidebar: const SizedBox.expand(),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final painter =
        tester
                .widget<CustomPaint>(
                  find.byKey(const ValueKey('app-left-sidebar-custom-paint')),
                )
                .painter!
            as AppSidebarSurfacePainter;
    expect(painter.color, const Color(0xFF221100));
  });

  testWidgets(
    'adaptive master-detail default detail pane stays opaque under acrylic',
    (tester) async {
      final theme = AppTheme.create(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
        transparentWindow: true,
      );
      final scheme = theme.colorScheme;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) =>
              AppAcrylicMaterial(visible: true, child: child!),
          home: Scaffold(
            body: AppAdaptiveMasterDetailLayout(
              detailKey: const ValueKey('adaptive-detail-surface'),
              master: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // A side/detail page is content, not the window root or the navigation.
      // Its default must stay on the opaque semantic role while the desktop
      // material is live so the desktop never shows through the detail pane.
      final detail = tester.widget<Material>(
        find.byKey(const ValueKey('adaptive-detail-surface')),
      );
      expect(detail.color, scheme.surfaceContainerLow);
      expect(detail.color!.a, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'adaptive master-detail detail keeps an explicit color override',
    (tester) async {
      const override = Color(0xFF102030);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              AppAcrylicMaterial(visible: true, child: child!),
          home: Scaffold(
            body: AppAdaptiveMasterDetailLayout(
              detailKey: const ValueKey('adaptive-detail-surface'),
              detailColor: override,
              master: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final detail = tester.widget<Material>(
        find.byKey(const ValueKey('adaptive-detail-surface')),
      );
      expect(detail.color, override);
    },
  );
}
