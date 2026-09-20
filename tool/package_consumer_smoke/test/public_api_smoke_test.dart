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

  test('tabs and detached windows share one stable package session', () {
    final workspace = AppTabbedWorkspaceController<String>();
    addTearDown(workspace.dispose);
    const editorTab = AppWorkspaceTabIdentity('tab-editor');
    const previewTab = AppWorkspaceTabIdentity('tab-preview');
    const editorSession = AppSessionIdentity('session-editor');

    workspace.openTab(
      tabIdentity: editorTab,
      sessionIdentity: editorSession,
      title: 'Editor',
      sourceId: 'document-a',
      source: 'draft-a',
    );
    workspace.openTab(
      tabIdentity: previewTab,
      sessionIdentity: const AppSessionIdentity('session-preview'),
      title: 'Preview',
      sourceId: 'preview-a',
      source: 'render-a',
    );

    expect(workspace.tabs.map((tab) => tab.identity), [editorTab, previewTab]);
    expect(workspace.selectTab(editorTab), isTrue);

    final detached = workspace.detachTab(editorTab);
    expect(detached, same(workspace.sessions[editorSession]));
    expect(detached!.attachment, AppSessionAttachment.detached);
    expect(detached.sourceAvailable, isFalse);
    expect(workspace.tabs.map((tab) => tab.identity), [previewTab]);
    expect(workspace.selectedTabIdentity, previewTab);

    final reattached = workspace.reattachWindow(
      sessionIdentity: editorSession,
      tabIdentity: editorTab,
      sourceId: 'document-b',
      source: 'draft-b',
    );
    expect(reattached?.sessionIdentity, editorSession);
    expect(workspace.sessions[editorSession], same(detached));
    expect(workspace.sessions[editorSession]!.source, 'draft-b');
    expect(workspace.selectedTabIdentity, editorTab);

    expect(workspace.detachTab(editorTab), same(detached));
    expect(workspace.closeDetachedWindow(editorSession), isTrue);
    expect(workspace.sessions[editorSession], isNull);
  });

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
