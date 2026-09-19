import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'detached session keeps identity through source removal and reattach',
    () {
      final registry = AppDetachableSessionRegistry<String>();
      addTearDown(registry.dispose);
      const identity = AppSessionIdentity('editor-1');

      final session = registry.attach(
        identity: identity,
        sourceId: 'source-a',
        source: 'draft',
      );
      registry.detach(identity);
      expect(session.attachment, AppSessionAttachment.detached);

      registry.removeSource('source-a');
      expect(session.sourceAvailable, isFalse);
      expect(registry[identity], same(session));
      expect(registry[identity]!.identity, same(session.identity));

      final reattached = registry.reattach(
        identity: identity,
        sourceId: 'source-b',
        source: 'restored',
      );
      expect(reattached, same(session));
      expect(reattached!.attachment, AppSessionAttachment.attached);
      expect(reattached.source, 'restored');

      registry.detach(identity);
      expect(registry.closeDetachedWindow(identity), isTrue);
      expect(session.attachment, AppSessionAttachment.closed);
      expect(registry[identity], isNull);
    },
  );

  test('motion and scene contracts are reachable from the public barrel', () {
    expect(
      AppMotionTokens.navigationIndicator.duration,
      const Duration(milliseconds: 280),
    );
    expect(AppMotionScenes.definitions.length, 8);
    const progress = MorphProgress(value: .5, velocity: 1);
    expect(progress.lerp(0, 10), 5);
  });

  test('platform contracts are reachable from the public barrel', () {
    const dynamicIsland = MethodChannelAppDynamicIslandMessagePlatform();
    const fileBrowser = IoAppFileBrowserPlatform();
    const openWith = MethodChannelAppOpenWithPlatform();
    expect(dynamicIsland, isA<AppDynamicIslandMessagePlatform>());
    expect(fileBrowser, isA<AppFileBrowserPlatform>());
    expect(openWith, isA<AppOpenWithPlatform>());
  });
}
