import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/shared/platform/app_dynamic_island_message_platform.dart';
import 'package:flutter_design/src/shared/widgets/app_dynamic_island_message.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('dynamic island shared motion contract is exact', () {
    expect(AppDynamicIslandMessageMotion.compactWidth, 120);
    expect(AppDynamicIslandMessageMotion.compactHeight, 27);
    expect(AppDynamicIslandMessageMotion.notificationWidth, 330);
    expect(AppDynamicIslandMessageMotion.notificationHeight, 82);
    expect(AppDynamicIslandMessageMotion.topOffset, 10);
    expect(AppDynamicIslandMessageMotion.springStiffness, .10);
    expect(AppDynamicIslandMessageMotion.springDamping, .68);
    expect(AppDynamicIslandMessageMotion.reverseMomentumRetention, .35);
    expect(AppDynamicIslandMessageMotion.retargetVelocityDistanceRatio, .20);
    expect(
      AppDynamicIslandMessageMotion.contentEnterDuration,
      const Duration(milliseconds: 220),
    );
    expect(
      AppDynamicIslandMessageMotion.contentExitDuration,
      const Duration(milliseconds: 280),
    );
  });

  test('controller exposes explicit show and dismiss state', () {
    final controller = AppDynamicIslandMessageController();
    const message = AppDynamicIslandMessageData(
      title: 'Build complete',
      message: 'Release artifacts are ready.',
    );
    controller.show(message);
    expect(controller.isShowing, isTrue);
    expect(controller.message, same(message));
    controller.dismiss();
    expect(controller.isShowing, isFalse);
    expect(controller.message, isNull);
    controller.dispose();
  });

  testWidgets(
    'message text keeps the final 330x82 layout while surface morphs',
    (tester) async {
      final controller = AppDynamicIslandMessageController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppDynamicIslandMessage(controller: controller),
            ),
          ),
        ),
      );

      controller.show(
        const AppDynamicIslandMessageData(
          title: 'External message',
          message: 'Text must not scale with the container.',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));

      final content = find.byKey(
        const ValueKey('app-dynamic-island-message-content'),
      );
      expect(content, findsOneWidget);
      expect(tester.getSize(content), const Size(330, 82));

      final surface = find.byKey(const ValueKey('app-dynamic-island-surface'));
      expect(surface, findsOneWidget);
      final movingSurfaceSize = tester.getSize(surface);
      expect(movingSurfaceSize.width, inInclusiveRange(120, 330));
      expect(movingSurfaceSize.height, inInclusiveRange(27, 82));
    },
  );

  test('catalog includes dynamic island as an app-owned control', () {
    final item = controlCatalog.singleWhere(
      (entry) => entry.id == 'app-dynamic-island-message',
    );
    expect(item.kind, ControlDemoKind.dynamicIslandMessage);
    expect(item.owned, isTrue);
  });

  test(
    'method-channel adapter serializes show and maps platform failures',
    () async {
      const platform = MethodChannelAppDynamicIslandMessagePlatform();
      const channel = MethodChannel(appDynamicIslandMessageChannel);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        switch (call.method) {
          case 'isSupported':
          case 'hasOverlayPermission':
            return true;
          case 'requestOverlayPermission':
            throw PlatformException(
              code: 'DENIED',
              message: 'Permission denied',
            );
          case 'show':
          case 'hide':
            return null;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      expect(await platform.isSupported(), isTrue);
      expect(await platform.hasOverlayPermission(), isTrue);
      await platform.showExternal(
        const AppDynamicIslandExternalMessage(
          appName: 'Luma UI Lab',
          title: 'Hello',
          message: 'Outside the app',
          duration: Duration(seconds: 3),
        ),
      );
      final show = calls.singleWhere((call) => call.method == 'show');
      final arguments = show.arguments! as Map<Object?, Object?>;
      expect(arguments['title'], 'Hello');
      expect(arguments['message'], 'Outside the app');
      expect(arguments['durationMs'], 3000);

      expect(
        platform.requestOverlayPermission,
        throwsA(
          isA<AppDynamicIslandMessagePlatformException>()
              .having((error) => error.code, 'code', 'DENIED')
              .having((error) => error.message, 'message', 'Permission denied'),
        ),
      );
    },
  );
}
