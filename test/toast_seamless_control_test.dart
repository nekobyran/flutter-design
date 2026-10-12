import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_seamless_card.dart';
import 'package:flutter_design/src/shared/widgets/app_toast.dart';

void main() {
  testWidgets('seamless card expands from its source and reverses on close', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: AppSeamlessCard(
                semanticLabel: '展开测试卡片',
                child: const SizedBox(
                  key: ValueKey('seamless-test-source'),
                  height: 96,
                  child: Center(child: Text('源卡片')),
                ),
                expandedBuilder: (context, dismiss) => Center(
                  child: IconButton(
                    key: const ValueKey('seamless-test-close'),
                    onPressed: dismiss,
                    tooltip: '关闭',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sourceRect = tester.getRect(
      find.byKey(const ValueKey('seamless-test-source')),
    );
    await tester.tap(find.text('源卡片'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.byKey(const ValueKey('app-seamless-card-surface')),
      findsOneWidget,
    );
    final firstFrameRect = tester.getRect(
      find.byKey(const ValueKey('app-seamless-card-surface')),
    );
    expect(firstFrameRect.center.dx, closeTo(sourceRect.center.dx, 2));

    await tester.pump(appSeamlessCardDuration);
    final expandedRect = tester.getRect(
      find.byKey(const ValueKey('app-seamless-card-surface')),
    );
    expect(expandedRect.width, greaterThan(sourceRect.width));
    expect(expandedRect.height, greaterThan(sourceRect.height));

    await tester.tap(find.byKey(const ValueKey('seamless-test-close')));
    await tester.pump();
    await tester.pump(appSeamlessCardReverseDuration);
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      find.byKey(const ValueKey('app-seamless-card-surface')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('seamless card can become a new card without scaling text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const targetRect = Rect.fromLTWH(500, 120, 320, 200);
    var backgroundTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                left: 20,
                top: 20,
                child: TextButton(
                  key: const ValueKey('seamless-card-background-action'),
                  onPressed: () => backgroundTaps++,
                  child: const Text('背景按钮'),
                ),
              ),
              Center(
                child: SizedBox(
                  width: 240,
                  child: AppSeamlessCard(
                    presentation: AppSeamlessCardPresentation.card,
                    targetRectBuilder: (context, sourceRect) => targetRect,
                    targetBorderRadius: BorderRadius.all(Radius.circular(22)),
                    child: const SizedBox(
                      height: 96,
                      child: Center(
                        child: Text(
                          '稳定源文字',
                          key: ValueKey('seamless-card-source-text'),
                        ),
                      ),
                    ),
                    expandedBuilder: (context, dismiss) => Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '目标卡片文字',
                            key: ValueKey('seamless-card-detail-text'),
                          ),
                          const Spacer(),
                          IconButton(
                            key: const ValueKey('seamless-card-target-close'),
                            onPressed: dismiss,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final initialSourceTextRect = tester.getRect(
      find.byKey(const ValueKey('seamless-card-source-text')),
    );
    await tester.tap(find.text('稳定源文字'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 112));

    final surface = find.byKey(const ValueKey('app-seamless-card-surface'));
    expect(surface, findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-seamless-card-backdrop')),
      findsNothing,
    );
    final sourceTextInTransform = find.descendant(
      of: surface,
      matching: find.byKey(const ValueKey('seamless-card-source-text')),
    );
    final detailTextInTransform = find.descendant(
      of: surface,
      matching: find.byKey(const ValueKey('seamless-card-detail-text')),
    );
    final midSourceTextRect = tester.getRect(sourceTextInTransform);
    final midDetailTextRect = tester.getRect(detailTextInTransform);
    expect(
      midSourceTextRect.height,
      closeTo(initialSourceTextRect.height, 0.01),
    );

    await tester.pump(const Duration(milliseconds: 220));
    final finalSurfaceRect = tester.getRect(surface);
    final finalDetailTextRect = tester.getRect(detailTextInTransform);
    expect(finalSurfaceRect.left, closeTo(targetRect.left, 0.5));
    expect(finalSurfaceRect.top, closeTo(targetRect.top, 0.5));
    expect(finalSurfaceRect.width, closeTo(targetRect.width, 0.5));
    expect(finalSurfaceRect.height, closeTo(targetRect.height, 0.5));
    expect(finalDetailTextRect.height, closeTo(midDetailTextRect.height, 0.01));

    await tester.tap(
      find.byKey(const ValueKey('seamless-card-background-action')),
    );
    await tester.pump();
    expect(backgroundTaps, 1);

    await tester.tap(find.byKey(const ValueKey('seamless-card-target-close')));
    await tester.pump(appSeamlessCardReverseDuration);
    await tester.pumpAndSettle();
    expect(surface, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom toast pauses lifetime while seamless detail is open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppToastController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppToastHost(
            controller: controller,
            child: const Center(child: Text('页面内容')),
          ),
        ),
      ),
    );

    final id = controller.show(
      title: '测试通知',
      message: '这是一段可以展开、选择和复制的 Toast 文本。',
      duration: const Duration(seconds: 8),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));

    final progressFinder = find.byKey(ValueKey('app-toast-progress-$id'));
    final progressBefore = tester
        .widget<LinearProgressIndicator>(progressFinder)
        .value!;
    expect(progressBefore, lessThan(1));
    expect(tester.getSize(progressFinder).height, 2);
    final scheme = Theme.of(tester.element(progressFinder)).colorScheme;
    final surfaceDecoration =
        tester
                .widget<Container>(
                  find
                      .ancestor(
                        of: progressFinder,
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;
    expect(surfaceDecoration.color, scheme.inverseSurface);
    expect(
      tester.widget<LinearProgressIndicator>(progressFinder).color,
      scheme.inversePrimary,
    );

    await tester.tap(find.text('测试通知'));
    await tester.pump();
    await tester.pump(appSeamlessCardDuration);
    expect(find.byKey(const ValueKey('app-toast-copy-all')), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
    expect(
      tester
          .widget<Opacity>(find.byKey(ValueKey('app-toast-source-$id')))
          .opacity,
      0,
    );

    final progressPaused = tester
        .widget<LinearProgressIndicator>(progressFinder)
        .value!;
    await tester.pump(const Duration(seconds: 1));
    final progressStillPaused = tester
        .widget<LinearProgressIndicator>(progressFinder)
        .value!;
    expect(progressStillPaused, closeTo(progressPaused, 0.0001));

    await tester.tap(find.byKey(const ValueKey('app-toast-detail-close')));
    await tester.pump();
    await tester.pump(
      appSeamlessCardReverseDuration - const Duration(milliseconds: 16),
    );
    expect(
      tester
          .widget<Opacity>(find.byKey(ValueKey('app-toast-source-$id')))
          .opacity,
      0,
    );
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(
      tester
          .widget<Opacity>(find.byKey(ValueKey('app-toast-source-$id')))
          .opacity,
      1,
    );
    await tester.pump(const Duration(milliseconds: 100));
    final progressAfterResume = tester
        .widget<LinearProgressIndicator>(progressFinder)
        .value!;
    expect(progressAfterResume, lessThan(progressPaused));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bottom toast supports right-swipe dismissal and three-height stack',
    (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppToastController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppToastHost(
              controller: controller,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      final ids = <int>[
        for (var index = 0; index < 5; index++)
          controller.show(
            title: '通知 ${index + 1}',
            message: '堆叠测试 ${index + 1}',
            duration: const Duration(seconds: 20),
          ),
      ];
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final list = find.byKey(const ValueKey('app-bottom-toast-list'));
      expect(list, findsOneWidget);
      expect(tester.getSize(list).height, lessThanOrEqualTo(246));
      expect(tester.widget<ListView>(list).clipBehavior, Clip.none);
      expect(
        find.ancestor(of: list, matching: find.byType(ClipRRect)),
        findsWidgets,
      );

      final dismissible = find.byKey(
        ValueKey('app-bottom-toast-dismiss-${ids.last}'),
      );
      await tester.drag(dismissible, const Offset(260, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(controller.items.any((item) => item.id == ids.last), isFalse);

      final scrollable = tester.state<ScrollableState>(
        find.descendant(of: list, matching: find.byType(Scrollable)),
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
      await tester.drag(list, const Offset(0, 120));
      await tester.pump();
      expect(scrollable.position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('top-right and top toasts support right-swipe dismissal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = AppToastController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppToastHost(
            controller: controller,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );

    final topRightId = controller.show(
      title: '右上通知',
      message: '向右滑出',
      placement: AppToastPlacement.topRight,
      duration: const Duration(seconds: 20),
    );
    final topId = controller.show(
      title: '上方通知',
      message: '向右滑出',
      placement: AppToastPlacement.top,
      duration: const Duration(seconds: 20),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));

    for (final id in <int>[topRightId, topId]) {
      final progressFinder = find.byKey(ValueKey('app-toast-progress-$id'));
      expect(tester.getSize(progressFinder).height, 2);
      final scheme = Theme.of(tester.element(progressFinder)).colorScheme;
      final surfaceDecoration =
          tester
                  .widget<Container>(
                    find
                        .ancestor(
                          of: progressFinder,
                          matching: find.byType(Container),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(surfaceDecoration.color, scheme.inverseSurface);
      expect(
        tester.widget<LinearProgressIndicator>(progressFinder).color,
        scheme.inversePrimary,
      );
    }
    expect(
      tester.widget<Text>(find.text('右上通知')).style?.color,
      Theme.of(
        tester.element(find.byKey(ValueKey('app-toast-progress-$topRightId'))),
      ).colorScheme.onInverseSurface,
    );
    expect(
      tester.widget<Text>(find.text('上方通知')).style?.color,
      Theme.of(
        tester.element(find.byKey(ValueKey('app-toast-progress-$topId'))),
      ).colorScheme.onInverseSurface,
    );

    final topRightDismiss = find.byKey(
      ValueKey('app-top-right-toast-dismiss-$topRightId'),
    );
    await tester.drag(topRightDismiss, const Offset(260, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.items.any((item) => item.id == topRightId), isFalse);
    expect(controller.items.any((item) => item.id == topId), isTrue);

    final topDismiss = find.byKey(ValueKey('app-top-toast-dismiss-$topId'));
    await tester.drag(topDismiss, const Offset(260, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(controller.items.any((item) => item.id == topId), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bottom toast grows from small to large while existing toasts reflow upward',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures();
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppToastController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppToastHost(
              controller: controller,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      final firstId = controller.show(
        title: '第一条',
        message: '旧通知只上移',
        duration: const Duration(seconds: 20),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 340));

      final firstScaleFinder = find.byKey(
        ValueKey('app-toast-entry-scale-$firstId'),
      );
      double firstScale() =>
          tester.widget<Transform>(firstScaleFinder).transform.storage[0];
      expect(firstScale(), closeTo(1, 0.001));
      final firstRectBefore = tester.getRect(firstScaleFinder);

      final secondId = controller.show(
        title: '第二条',
        message: '新通知由小到大',
        duration: const Duration(seconds: 20),
      );
      await tester.pump();

      final secondScaleFinder = find.byKey(
        ValueKey('app-toast-entry-scale-$secondId'),
      );
      double secondScale() =>
          tester.widget<Transform>(secondScaleFinder).transform.storage[0];
      expect(secondScale(), closeTo(.70, 0.001));
      expect(firstScale(), closeTo(1, 0.001));
      expect(
        tester.getRect(firstScaleFinder).top,
        closeTo(firstRectBefore.top, 0.5),
      );

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 110));
      expect(secondScale(), greaterThan(.70));
      expect(secondScale(), lessThan(1));
      expect(firstScale(), closeTo(1, 0.001));
      final midRect = tester.getRect(firstScaleFinder);
      expect(midRect.top, lessThan(firstRectBefore.top));

      await tester.pump(const Duration(milliseconds: 320));
      expect(secondScale(), closeTo(1, 0.001));
      expect(firstScale(), closeTo(1, 0.001));
      expect(tester.getRect(firstScaleFinder).top, lessThan(midRect.top));
      expect(tester.takeException(), isNull);
    },
  );
}
