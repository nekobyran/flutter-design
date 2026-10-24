import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pushes [child] onto a navigator that can then pop, which is the situation a
/// master-detail pane sits in: the layout's own route is on the stack, so
/// `Navigator.canPop()` is true even though the pane is not a route of its own.
Future<GlobalKey<NavigatorState>> _pushPoppable(
  WidgetTester tester,
  Widget child,
) async {
  final navigatorKey = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigatorKey,
      home: const Scaffold(body: SizedBox.shrink()),
    ),
  );
  navigatorKey.currentState!.push<void>(
    MaterialPageRoute<void>(builder: (_) => Scaffold(body: child)),
  );
  await tester.pumpAndSettle();
  return navigatorKey;
}

void main() {
  group('AppAcrylicMaterial', () {
    testWidgets('reports the material as unavailable outside the scope', (
      tester,
    ) async {
      late bool visible;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              visible = AppAcrylicMaterial.isVisible(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      // A subtree mounted without the scope must stay opaque: assuming a live
      // material there would expose whatever is behind the window.
      expect(visible, isFalse);
    });

    testWidgets('carries the platform answer down the subtree', (tester) async {
      late bool insideVisible;
      late Color insideFill;

      await tester.pumpWidget(
        MaterialApp(
          home: AppAcrylicMaterial(
            visible: true,
            child: Builder(
              builder: (context) {
                insideVisible = AppAcrylicMaterial.isVisible(context);
                insideFill = AppAcrylicMaterial.windowFill(
                  context,
                  const Color(0xFF112233),
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(insideVisible, isTrue);
      // The live material is the bottom-most visible layer, so the layer sitting
      // on it must paint nothing.
      expect(insideFill, Colors.transparent);
    });

    testWidgets('keeps the opaque fill when the material is not visible', (
      tester,
    ) async {
      late Color fill;
      const opaque = Color(0xFF112233);

      await tester.pumpWidget(
        MaterialApp(
          home: AppAcrylicMaterial(
            visible: false,
            child: Builder(
              builder: (context) {
                fill = AppAcrylicMaterial.windowFill(context, opaque);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(fill, opaque);
    });

    testWidgets('rebuilds dependents when the material state changes', (
      tester,
    ) async {
      final fills = <Color>[];
      const opaque = Color(0xFF112233);
      final enabled = ValueNotifier<bool>(false);

      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<bool>(
            valueListenable: enabled,
            builder: (context, visible, _) => AppAcrylicMaterial(
              visible: visible,
              child: Builder(
                builder: (context) {
                  fills.add(AppAcrylicMaterial.windowFill(context, opaque));
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      enabled.value = true;
      await tester.pump();

      expect(fills.first, opaque);
      expect(fills.last, Colors.transparent);
      enabled.dispose();
    });
    testWidgets('surface resolves the inherited material below the publisher', (
      tester,
    ) async {
      const opaque = Color(0xFF112233);
      const acrylicTint = Color(0x80112233);

      await tester.pumpWidget(
        const MaterialApp(
          home: AppAcrylicMaterial(
            visible: true,
            child: AppAcrylicSurface(
              opaqueColor: opaque,
              acrylicColor: acrylicTint,
              child: SizedBox.shrink(),
            ),
          ),
        ),
      );

      final surfaceBox = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(AppAcrylicSurface),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(surfaceBox.color, acrylicTint);
    });
  });

  group('AppMasterDetailPaneHeader', () {
    testWidgets('does not imply a back button for a pane', (tester) async {
      final navigatorKey = await _pushPoppable(
        tester,
        const AppMasterDetailPaneHeader(title: '详情'),
      );

      // The enclosing route can pop, but the pane is not a route of its own:
      // the master it belongs to is already on screen beside it. Deriving a back
      // button from the navigator put one on every detail pane.
      expect(navigatorKey.currentState!.canPop(), isTrue);
      expect(
        find.byKey(const ValueKey('app-pane-header-auto-back')),
        findsNothing,
      );
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    });

    testWidgets(
      'renders an explicit back affordance when the host passes one',
      (tester) async {
        var tapped = false;
        await _pushPoppable(
          tester,
          AppMasterDetailPaneHeader(
            title: '设置',
            leading: IconButton(
              tooltip: '返回',
              onPressed: () => tapped = true,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ),
        );

        // Exiting the layout is the master pane's concern, so a host that needs
        // the affordance passes one and it must be rendered as given.
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        expect(tapped, isTrue);
      },
    );

    testWidgets('opting back in restores the automatic button', (tester) async {
      await _pushPoppable(
        tester,
        const AppMasterDetailPaneHeader(
          title: '详情',
          automaticallyImplyLeading: true,
        ),
      );

      expect(
        find.byKey(const ValueKey('app-pane-header-auto-back')),
        findsOneWidget,
      );
    });

    testWidgets('opt-in stays empty while the pane sits on a root route', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppMasterDetailPaneHeader(
              title: '主列表',
              automaticallyImplyLeading: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The pane opted in, but its route is the only page on the stack: there
      // is nothing to dismiss, so the reserved leading slot stays empty.
      expect(
        find.byKey(const ValueKey('app-pane-header-auto-back')),
        findsNothing,
      );
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    });
  });
}
