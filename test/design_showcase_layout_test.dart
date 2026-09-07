import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/src/shared/widgets/adaptive_master_detail_layout.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_multi_select_action_bar.dart';
import 'package:flutter_design/src/shared/widgets/app_material_dialog.dart';

void main() {
  testWidgets('material dialog route removes motion when requested', (
    tester,
  ) async {
    late BuildContext routeContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            routeContext = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    final route = AppMaterialDialogRoute<void>(
      context: routeContext,
      builder: (_) => const AlertDialog(title: Text('减少动态')),
      reduceMotion: true,
    );
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
    route.dispose();
  });

  testWidgets('landscape master pane uses adaptive Animeko widths', (
    tester,
  ) async {
    const masterKey = ValueKey('adaptive-master-pane');

    Future<void> pumpAtWidth(double width, {double? overrideWidth}) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppAdaptiveMasterDetailLayout(
              masterKey: masterKey,
              masterWidth: overrideWidth,
              master: const SizedBox.expand(),
              detail: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAtWidth(1000);
    expect(tester.getSize(find.byKey(masterKey)).width, 360);
    await pumpAtWidth(1301);
    expect(tester.getSize(find.byKey(masterKey)).width, 412);
    await pumpAtWidth(1301, overrideWidth: 300);
    expect(tester.getSize(find.byKey(masterKey)).width, 300);
  });

  testWidgets('mobile multi-select standard is a full-width 64dp bottom bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: AppPinnedMultiSelectLayout(
            pinnedBarKey: const ValueKey('pinned-multi-select-bar'),
            platform: TargetPlatform.android,
            selectedCount: 1,
            totalCount: 3,
            onToggleSelectAll: () {},
            actions: [
              AppMultiSelectAction(
                label: '复制',
                icon: Icons.copy_rounded,
                onPressed: () {},
              ),
            ],
            child: ListView(children: const [SizedBox(height: 1200)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bar = find.byKey(const ValueKey('pinned-multi-select-bar'));
    expect(tester.getSize(bar), const Size(420, 64));
    expect(tester.getBottomRight(bar).dy, 800);

    final countLabel = find.text('已选 1');
    final copyButton = find.ancestor(
      of: find.byIcon(Icons.copy_rounded),
      matching: find.byType(IconButton),
    );
    expect(tester.getRect(copyButton).right, closeTo(416, 0.1));
    expect(
      tester.getRect(copyButton).left - tester.getRect(countLabel).right,
      greaterThan(48),
    );
  });
}
