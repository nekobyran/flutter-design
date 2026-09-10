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

    await tester.tap(find.text('测试通知'));
    await tester.pump();
    await tester.pump(appSeamlessCardDuration);
    expect(find.byKey(const ValueKey('app-toast-copy-all')), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);

    final progressPaused = tester
        .widget<LinearProgressIndicator>(progressFinder)
        .value!;
    await tester.pump(const Duration(seconds: 1));
    final progressStillPaused = tester
        .widget<LinearProgressIndicator>(progressFinder)
        .value!;
    expect(progressStillPaused, closeTo(progressPaused, 0.0001));

    await tester.tap(find.byKey(const ValueKey('app-toast-detail-close')));
    await tester.pump(appSeamlessCardReverseDuration);
    await tester.pump(const Duration(milliseconds: 400));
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

      final dismissible = find.byKey(
        ValueKey('app-bottom-toast-dismiss-${ids.last}'),
      );
      await tester.drag(dismissible, const Offset(260, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 220));

      expect(controller.items.any((item) => item.id == ids.last), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
