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

  test('tabs and detached windows share one stable package session', () async {
    final workspace = AppTabbedWorkspaceController<String>();
    addTearDown(workspace.dispose);
    final host = _FakeWorkspaceHost<String>();
    const editorTab = AppWorkspaceTabIdentity('tab-editor');
    const previewTab = AppWorkspaceTabIdentity('tab-preview');
    const editorSession = AppSessionIdentity('session-editor');

    expect(
      workspace
          .openTab(
            tabIdentity: editorTab,
            sessionIdentity: editorSession,
            title: 'Editor',
            sourceId: 'document-a',
            source: 'draft-a',
          )
          .isSuccess,
      isTrue,
    );
    expect(
      workspace
          .openTab(
            tabIdentity: previewTab,
            sessionIdentity: const AppSessionIdentity('session-preview'),
            title: 'Preview',
            sourceId: 'preview-a',
            source: 'render-a',
          )
          .isSuccess,
      isTrue,
    );

    expect(workspace.tabs.map((tab) => tab.identity), [editorTab, previewTab]);
    expect(workspace.selectTab(editorTab), isTrue);

    final detached = await workspace.detachTabToWindow(
      tabIdentity: editorTab,
      targetIdentity: const AppWorkspaceHostIdentity('window-editor-1'),
      host: host,
    );
    expect(detached.isSuccess, isTrue);
    final session = detached.value!.session;
    expect(session, same(workspace.sessions[editorSession]));
    expect(session.attachment, AppSessionAttachment.detached);
    expect(session.sourceAvailable, isFalse);
    expect(workspace.tabs.map((tab) => tab.identity), [previewTab]);
    expect(workspace.selectedTabIdentity, previewTab);

    final reattached = await workspace.reattachWindow(
      sessionIdentity: editorSession,
      tabIdentity: editorTab,
      sourceId: 'document-b',
      source: 'draft-b',
    );
    expect(reattached.isSuccess, isTrue);
    expect(reattached.value!.sessionIdentity, editorSession);
    expect(workspace.sessions[editorSession], same(session));
    expect(workspace.sessions[editorSession]!.source, 'draft-b');
    expect(workspace.selectedTabIdentity, editorTab);

    final redetached = await workspace.detachTabToWindow(
      tabIdentity: editorTab,
      targetIdentity: const AppWorkspaceHostIdentity('window-editor-2'),
      host: host,
    );
    expect(redetached.isSuccess, isTrue);
    final closed = await workspace.requestCloseDetachedWindow(editorSession);
    expect(closed.isSuccess, isTrue);
    expect(workspace.sessions[editorSession], isNull);
  });

  test('failed detach rolls back source state and can retry', () async {
    final workspace = AppTabbedWorkspaceController<String>();
    addTearDown(workspace.dispose);
    final host = _FakeWorkspaceHost<String>()..failAttach = true;
    const tab = AppWorkspaceTabIdentity('tab-retry');
    const session = AppSessionIdentity('session-retry');
    const target = AppWorkspaceHostIdentity('window-retry');

    expect(
      workspace
          .openTab(
            tabIdentity: tab,
            sessionIdentity: session,
            title: 'Retry',
            sourceId: 'retry-source',
            source: 'draft',
          )
          .isSuccess,
      isTrue,
    );

    final failed = await workspace.detachTabToWindow(
      tabIdentity: tab,
      targetIdentity: target,
      host: host,
    );
    expect(failed.isSuccess, isFalse);
    expect(failed.failureCode, AppWorkspaceFailureCode.hostAttachFailed);
    expect(host.rollbackCount, 1);
    expect(workspace.tabs.single.identity, tab);
    expect(
      workspace.sessions[session]!.attachment,
      AppSessionAttachment.attached,
    );
    expect(workspace.sessions[session]!.source, 'draft');

    host.failAttach = false;
    final retried = await workspace.detachTabToWindow(
      tabIdentity: tab,
      targetIdentity: target,
      host: host,
    );
    expect(retried.isSuccess, isTrue);
    expect(workspace.tabs, isEmpty);
    expect(
      workspace.sessions[session]!.attachment,
      AppSessionAttachment.detached,
    );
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

final class _FakeWorkspaceHost<T> implements AppWorkspaceWindowHost<T> {
  bool failAttach = false;
  int rollbackCount = 0;

  @override
  Future<AppWorkspacePendingHost> openPendingHost(
    AppWorkspacePendingHostRequest<T> request,
  ) async {
    return AppWorkspacePendingHost(
      identity: request.targetIdentity,
      token: request.transferIdentity,
    );
  }

  @override
  Future<void> attachPendingHost(
    AppWorkspacePendingHost pendingHost,
    AppWorkspacePendingHostRequest<T> request,
  ) async {
    if (failAttach) throw StateError('attach failed');
  }

  @override
  Future<bool> requestCloseHost(
    AppWorkspacePendingHost host,
    AppWorkspaceCloseReason reason,
  ) async {
    return true;
  }

  @override
  Future<void> rollbackPendingHost(AppWorkspacePendingHost host) async {
    rollbackCount += 1;
  }

  @override
  Future<void> disposeHost(AppWorkspacePendingHost host) async {}
}
