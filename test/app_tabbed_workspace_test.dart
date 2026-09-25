import 'dart:async';

import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTabbedWorkspaceController initial state', () {
    test('rejects duplicate tab identities', () {
      expect(
        () => AppTabbedWorkspaceController<String>(
          initialTabs: [
            _tab('tab-a', 'session-a', 'source-a'),
            _tab('tab-a', 'session-b', 'source-b'),
          ],
        ),
        throwsA(
          isA<AppWorkspaceStateException>().having(
            (error) => error.code,
            'code',
            AppWorkspaceFailureCode.duplicateTabIdentity,
          ),
        ),
      );
    });

    test('rejects duplicate session identities', () {
      expect(
        () => AppTabbedWorkspaceController<String>(
          initialTabs: [
            _tab('tab-a', 'session-a', 'source-a'),
            _tab('tab-b', 'session-a', 'source-b'),
          ],
        ),
        throwsA(
          isA<AppWorkspaceStateException>().having(
            (error) => error.code,
            'code',
            AppWorkspaceFailureCode.duplicateSessionIdentity,
          ),
        ),
      );
    });

    test('rejects duplicate source ids', () {
      expect(
        () => AppTabbedWorkspaceController<String>(
          initialTabs: [
            _tab('tab-a', 'session-a', 'source-a'),
            _tab('tab-b', 'session-b', 'source-a'),
          ],
        ),
        throwsA(
          isA<AppWorkspaceStateException>().having(
            (error) => error.code,
            'code',
            AppWorkspaceFailureCode.duplicateSourceId,
          ),
        ),
      );
    });

    test('rejects an invalid restored selected id', () {
      expect(
        () => AppTabbedWorkspaceController<String>(
          initialTabs: [_tab('tab-a', 'session-a', 'source-a')],
          selectedTabIdentity: const AppWorkspaceTabIdentity('missing'),
        ),
        throwsA(
          isA<AppWorkspaceStateException>().having(
            (error) => error.code,
            'code',
            AppWorkspaceFailureCode.invalidSelectedIdentity,
          ),
        ),
      );
    });
  });

  group('tab identity, selection, and reorder', () {
    test('open rejects duplicate tab/session/source ids without mutation', () {
      final controller = AppTabbedWorkspaceController<String>();
      addTearDown(controller.dispose);

      expect(
        controller
            .openTab(
              tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
              sessionIdentity: const AppSessionIdentity('session-a'),
              title: 'A',
              sourceId: 'source-a',
              source: 'payload-a',
            )
            .isSuccess,
        isTrue,
      );

      final duplicateTab = controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        sessionIdentity: const AppSessionIdentity('session-b'),
        title: 'B',
        sourceId: 'source-b',
        source: 'payload-b',
      );
      final duplicateSession = controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-b'),
        sessionIdentity: const AppSessionIdentity('session-a'),
        title: 'B',
        sourceId: 'source-b',
        source: 'payload-b',
      );
      final duplicateSource = controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-c'),
        sessionIdentity: const AppSessionIdentity('session-c'),
        title: 'C',
        sourceId: 'source-a',
        source: 'payload-c',
      );

      expect(
        duplicateTab.failureCode,
        AppWorkspaceFailureCode.duplicateTabIdentity,
      );
      expect(
        duplicateSession.failureCode,
        AppWorkspaceFailureCode.duplicateSessionIdentity,
      );
      expect(
        duplicateSource.failureCode,
        AppWorkspaceFailureCode.duplicateSourceId,
      );
      expect(controller.tabs.map((tab) => tab.identity.value), ['tab-a']);
      expect(controller.selectedTabIdentity?.value, 'tab-a');
    });

    test('invalid selection does not replace the current selection', () {
      final controller = _controllerWithThreeTabs();
      addTearDown(controller.dispose);

      expect(
        controller.selectTab(const AppWorkspaceTabIdentity('tab-b')),
        isTrue,
      );
      expect(
        controller.selectTab(const AppWorkspaceTabIdentity('missing')),
        isFalse,
      );
      expect(controller.selectedTabIdentity?.value, 'tab-b');
    });

    test('reorder uses final-index semantics and rejects both boundaries', () {
      final controller = _controllerWithThreeTabs();
      addTearDown(controller.dispose);

      final moved = controller.reorderTab(
        const AppWorkspaceTabIdentity('tab-a'),
        2,
      );
      expect(moved.isSuccess, isTrue);
      expect(moved.value?.fromIndex, 0);
      expect(moved.value?.toIndex, 2);
      expect(moved.value?.changed, isTrue);
      expect(controller.tabs.map((tab) => tab.identity.value), [
        'tab-b',
        'tab-c',
        'tab-a',
      ]);

      final before = controller.tabs.map((tab) => tab.identity.value).toList();
      expect(
        controller
            .reorderTab(const AppWorkspaceTabIdentity('tab-a'), -1)
            .failureCode,
        AppWorkspaceFailureCode.invalidReorderIndex,
      );
      expect(
        controller
            .reorderTab(const AppWorkspaceTabIdentity('tab-a'), 3)
            .failureCode,
        AppWorkspaceFailureCode.invalidReorderIndex,
      );
      expect(controller.tabs.map((tab) => tab.identity.value).toList(), before);
    });
  });

  group('two-phase detach transaction', () {
    test('pending host opens while source still owns the tab', () async {
      final controller = _controllerWithThreeTabs();
      addTearDown(controller.dispose);
      final host = _FakeHost<String>();
      host.onOpen = () {
        expect(
          controller.tabs.map((tab) => tab.identity.value),
          contains('tab-b'),
        );
        final session =
            controller.sessions[const AppSessionIdentity('session-b')];
        expect(session?.attachment, AppSessionAttachment.attached);
        expect(session?.sourceAvailable, isTrue);
      };
      host.onAttach = () {
        expect(
          controller.tabs.map((tab) => tab.identity.value),
          isNot(contains('tab-b')),
        );
        final session =
            controller.sessions[const AppSessionIdentity('session-b')];
        expect(session?.attachment, AppSessionAttachment.detached);
        expect(session?.sourceAvailable, isFalse);
      };

      final result = await controller.detachTabToWindow(
        tabIdentity: const AppWorkspaceTabIdentity('tab-b'),
        targetIdentity: const AppWorkspaceHostIdentity('window-b'),
        host: host,
      );

      expect(result.isSuccess, isTrue);
      expect(result.value?.session.identity.value, 'session-b');
      expect(result.value?.host.identity.value, 'window-b');
      expect(host.openCalls, 1);
      expect(host.attachCalls, 1);
    });

    test('minimum window size is clamped before host open', () async {
      final controller = _controllerWithThreeTabs();
      addTearDown(controller.dispose);
      final host = _FakeHost<String>();

      final result = await controller.detachTabToWindow(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        targetIdentity: const AppWorkspaceHostIdentity('window-a'),
        host: host,
        requestedWindowSize: const AppWorkspaceWindowSize(
          width: 100,
          height: 120,
        ),
      );

      expect(result.isSuccess, isTrue);
      expect(
        host.lastRequest?.windowSize,
        const AppWorkspaceWindowSize(width: 720, height: 560),
      );
    });

    test('host open failure leaves source and selection untouched', () async {
      final controller = _controllerWithThreeTabs();
      addTearDown(controller.dispose);
      controller.selectTab(const AppWorkspaceTabIdentity('tab-b'));
      final host = _FakeHost<String>()..openError = StateError('open failed');

      final result = await controller.detachTabToWindow(
        tabIdentity: const AppWorkspaceTabIdentity('tab-b'),
        targetIdentity: const AppWorkspaceHostIdentity('window-b'),
        host: host,
      );

      expect(result.failureCode, AppWorkspaceFailureCode.hostOpenFailed);
      expect(result.phase, AppWorkspaceTransferPhase.openPendingHost);
      expect(controller.tabs.map((tab) => tab.identity.value), [
        'tab-a',
        'tab-b',
        'tab-c',
      ]);
      expect(controller.selectedTabIdentity?.value, 'tab-b');
      final session =
          controller.sessions[const AppSessionIdentity('session-b')];
      expect(session?.attachment, AppSessionAttachment.attached);
      expect(session?.sourceAvailable, isTrue);
      expect(host.rollbackCalls, 0);
    });

    test(
      'host identity mismatch aborts pending host before source removal',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final host = _FakeHost<String>()
          ..returnedIdentity = const AppWorkspaceHostIdentity('wrong-window');

        final result = await controller.detachTabToWindow(
          tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
          targetIdentity: const AppWorkspaceHostIdentity('window-a'),
          host: host,
        );

        expect(result.failureCode, AppWorkspaceFailureCode.hostTargetMismatch);
        expect(host.rollbackCalls, 1);
        expect(controller.tabs.map((tab) => tab.identity.value), [
          'tab-a',
          'tab-b',
          'tab-c',
        ]);
        expect(
          controller
              .sessions[const AppSessionIdentity('session-a')]
              ?.sourceAvailable,
          isTrue,
        );
      },
    );

    test(
      'attach failure restores source position, selection, and session',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        controller.selectTab(const AppWorkspaceTabIdentity('tab-b'));
        final host = _FakeHost<String>()
          ..attachError = StateError('attach failed');

        final result = await controller.detachTabToWindow(
          tabIdentity: const AppWorkspaceTabIdentity('tab-b'),
          targetIdentity: const AppWorkspaceHostIdentity('window-b'),
          host: host,
        );

        expect(result.failureCode, AppWorkspaceFailureCode.hostAttachFailed);
        expect(result.phase, AppWorkspaceTransferPhase.attach);
        expect(controller.tabs.map((tab) => tab.identity.value), [
          'tab-a',
          'tab-b',
          'tab-c',
        ]);
        expect(controller.selectedTabIdentity?.value, 'tab-b');
        final session =
            controller.sessions[const AppSessionIdentity('session-b')];
        expect(session?.attachment, AppSessionAttachment.attached);
        expect(session?.sourceAvailable, isTrue);
        expect(host.rollbackCalls, 1);
      },
    );

    test(
      'rollback failure is reported but source restoration still wins',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final host = _FakeHost<String>()
          ..attachError = StateError('attach failed')
          ..rollbackError = StateError('rollback cleanup failed');

        final result = await controller.detachTabToWindow(
          tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
          targetIdentity: const AppWorkspaceHostIdentity('window-a'),
          host: host,
        );

        expect(result.failureCode, AppWorkspaceFailureCode.hostAttachFailed);
        expect(result.rollbackError, isA<StateError>());
        expect(controller.tabs.map((tab) => tab.identity.value), [
          'tab-a',
          'tab-b',
          'tab-c',
        ]);
        expect(
          controller
              .sessions[const AppSessionIdentity('session-a')]
              ?.attachment,
          AppSessionAttachment.attached,
        );
      },
    );

    test('committed target identity cannot be reused', () async {
      final controller = _controllerWithThreeTabs();
      addTearDown(controller.dispose);
      final host = _FakeHost<String>();

      expect(
        (await controller.detachTabToWindow(
          tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
          targetIdentity: const AppWorkspaceHostIdentity('window-shared'),
          host: host,
        )).isSuccess,
        isTrue,
      );

      final second = await controller.detachTabToWindow(
        tabIdentity: const AppWorkspaceTabIdentity('tab-b'),
        targetIdentity: const AppWorkspaceHostIdentity('window-shared'),
        host: host,
      );

      expect(second.failureCode, AppWorkspaceFailureCode.duplicateTarget);
      expect(second.phase, AppWorkspaceTransferPhase.reserve);
      expect(host.openCalls, 1);
      expect(
        controller.tabs.map((tab) => tab.identity.value),
        contains('tab-b'),
      );
    });

    test(
      'second drag of the same tab is rejected while attach is pending',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final attachGate = Completer<void>();
        final host = _FakeHost<String>()..attachGate = attachGate;

        final first = controller.detachTabToWindow(
          tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
          targetIdentity: const AppWorkspaceHostIdentity('window-a'),
          host: host,
        );
        await _waitUntil(() => host.attachCalls == 1);

        final second = await controller.detachTabToWindow(
          tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
          targetIdentity: const AppWorkspaceHostIdentity('window-b'),
          host: host,
        );
        expect(second.failureCode, AppWorkspaceFailureCode.transferInProgress);
        expect(second.phase, AppWorkspaceTransferPhase.reserve);

        attachGate.complete();
        expect((await first).isSuccess, isTrue);
      },
    );
  });

  group('reattach and close ownership', () {
    test(
      'reattach host veto preserves detached ownership and dirty state',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final host = _FakeHost<String>();
        expect(
          (await controller.detachTabToWindow(
            tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
            targetIdentity: const AppWorkspaceHostIdentity('window-a'),
            host: host,
          )).isSuccess,
          isTrue,
        );
        expect(
          controller
              .setTabUnsaved(const AppWorkspaceTabIdentity('tab-a'), true)
              .isSuccess,
          isTrue,
        );
        host.closeAllowed = false;

        final result = await controller.reattachWindow(
          sessionIdentity: const AppSessionIdentity('session-a'),
          tabIdentity: const AppWorkspaceTabIdentity('tab-a-returned'),
          sourceId: 'source-a-returned',
          source: 'payload-a-returned',
        );

        expect(result.failureCode, AppWorkspaceFailureCode.hostCloseVetoed);
        expect(
          controller
              .sessions[const AppSessionIdentity('session-a')]
              ?.attachment,
          AppSessionAttachment.detached,
        );
        expect(
          controller.tabs.map((tab) => tab.identity.value),
          isNot(contains('tab-a-returned')),
        );
      },
    );

    test(
      'reattach rejects duplicate tab and source targets before host close',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final host = _FakeHost<String>();
        expect(
          (await controller.detachTabToWindow(
            tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
            targetIdentity: const AppWorkspaceHostIdentity('window-a'),
            host: host,
          )).isSuccess,
          isTrue,
        );

        final duplicateTab = await controller.reattachWindow(
          sessionIdentity: const AppSessionIdentity('session-a'),
          tabIdentity: const AppWorkspaceTabIdentity('tab-b'),
          sourceId: 'source-new',
          source: 'payload-new',
        );
        final duplicateSource = await controller.reattachWindow(
          sessionIdentity: const AppSessionIdentity('session-a'),
          tabIdentity: const AppWorkspaceTabIdentity('tab-new'),
          sourceId: 'source-b',
          source: 'payload-new',
        );

        expect(
          duplicateTab.failureCode,
          AppWorkspaceFailureCode.duplicateTabIdentity,
        );
        expect(
          duplicateSource.failureCode,
          AppWorkspaceFailureCode.duplicateSourceId,
        );
        expect(host.closeCalls, 0);
      },
    );

    test(
      'successful reattach keeps session identity and unsaved state',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final host = _FakeHost<String>();
        expect(
          (await controller.detachTabToWindow(
            tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
            targetIdentity: const AppWorkspaceHostIdentity('window-a'),
            host: host,
          )).isSuccess,
          isTrue,
        );
        controller.setTabUnsaved(const AppWorkspaceTabIdentity('tab-a'), true);

        final result = await controller.reattachWindow(
          sessionIdentity: const AppSessionIdentity('session-a'),
          tabIdentity: const AppWorkspaceTabIdentity('tab-a-returned'),
          sourceId: 'source-a-returned',
          source: 'payload-a-returned',
        );

        expect(result.isSuccess, isTrue);
        expect(result.value?.sessionIdentity.value, 'session-a');
        expect(result.value?.hasUnsavedChanges, isTrue);
        expect(
          controller
              .sessions[const AppSessionIdentity('session-a')]
              ?.attachment,
          AppSessionAttachment.attached,
        );
        expect(
          controller
              .sessions[const AppSessionIdentity('session-a')]
              ?.sourceAvailable,
          isTrue,
        );
        expect(host.closeReasons, [AppWorkspaceCloseReason.reattach]);
      },
    );

    test('unsaved attached tab is vetoed without a close guard', () async {
      var disposeCalls = 0;
      final controller = AppTabbedWorkspaceController<String>(
        sourceDisposer: (_) => disposeCalls += 1,
      );
      addTearDown(controller.dispose);
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        sessionIdentity: const AppSessionIdentity('session-a'),
        title: 'A',
        sourceId: 'source-a',
        source: 'payload-a',
        hasUnsavedChanges: true,
      );

      final result = await controller.requestCloseTab(
        const AppWorkspaceTabIdentity('tab-a'),
      );

      expect(result.failureCode, AppWorkspaceFailureCode.closeVetoed);
      expect(controller.tabs, hasLength(1));
      expect(disposeCalls, 0);
    });

    test('close guard veto and guard exception preserve the tab', () async {
      var mode = 0;
      final controller = AppTabbedWorkspaceController<String>(
        closeGuard: (_, _) {
          if (mode == 0) return false;
          throw StateError('guard failed');
        },
      );
      addTearDown(controller.dispose);
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        sessionIdentity: const AppSessionIdentity('session-a'),
        title: 'A',
        sourceId: 'source-a',
        source: 'payload-a',
      );

      final veto = await controller.requestCloseTab(
        const AppWorkspaceTabIdentity('tab-a'),
      );
      mode = 1;
      final failed = await controller.requestCloseTab(
        const AppWorkspaceTabIdentity('tab-a'),
      );

      expect(veto.failureCode, AppWorkspaceFailureCode.closeVetoed);
      expect(failed.failureCode, AppWorkspaceFailureCode.closeGuardFailed);
      expect(failed.error, isA<StateError>());
      expect(controller.tabs, hasLength(1));
    });

    test('async close guard reserves ownership against drag', () async {
      final guardGate = Completer<bool>();
      final controller = AppTabbedWorkspaceController<String>(
        closeGuard: (_, _) => guardGate.future,
      );
      addTearDown(controller.dispose);
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        sessionIdentity: const AppSessionIdentity('session-a'),
        title: 'A',
        sourceId: 'source-a',
        source: 'payload-a',
      );
      final closeFuture = controller.requestCloseTab(
        const AppWorkspaceTabIdentity('tab-a'),
      );
      await Future<void>.delayed(Duration.zero);

      final drag = await controller.detachTabToWindow(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        targetIdentity: const AppWorkspaceHostIdentity('window-a'),
        host: _FakeHost<String>(),
      );
      expect(drag.failureCode, AppWorkspaceFailureCode.transferInProgress);

      guardGate.complete(true);
      expect((await closeFuture).isSuccess, isTrue);
    });

    test(
      'detached window close veto preserves session and source payload',
      () async {
        final controller = _controllerWithThreeTabs();
        addTearDown(controller.dispose);
        final host = _FakeHost<String>();
        expect(
          (await controller.detachTabToWindow(
            tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
            targetIdentity: const AppWorkspaceHostIdentity('window-a'),
            host: host,
          )).isSuccess,
          isTrue,
        );
        host.closeAllowed = false;

        final result = await controller.requestCloseDetachedWindow(
          const AppSessionIdentity('session-a'),
        );

        expect(result.failureCode, AppWorkspaceFailureCode.hostCloseVetoed);
        expect(
          controller
              .sessions[const AppSessionIdentity('session-a')]
              ?.attachment,
          AppSessionAttachment.detached,
        );
        expect(controller.detachedSessions, hasLength(1));
      },
    );

    test('successful logical close disposes each source once', () async {
      final disposeCounts = <String, int>{};
      final controller = AppTabbedWorkspaceController<String>(
        sourceDisposer: (source) {
          disposeCounts.update(source, (value) => value + 1, ifAbsent: () => 1);
        },
      );
      addTearDown(controller.dispose);
      controller.openTab(
        tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
        sessionIdentity: const AppSessionIdentity('session-a'),
        title: 'A',
        sourceId: 'source-a',
        source: 'payload-a',
      );

      final result = await controller.requestCloseTab(
        const AppWorkspaceTabIdentity('tab-a'),
      );

      expect(result.isSuccess, isTrue);
      expect(disposeCounts['payload-a'], 1);
      expect(
        controller.sessions[const AppSessionIdentity('session-a')],
        isNull,
      );

      controller.dispose();
      expect(disposeCounts['payload-a'], 1);
    });

    test(
      'dispose force-cleans a detached host and source exactly once',
      () async {
        final disposeCounts = <String, int>{};
        final controller = AppTabbedWorkspaceController<String>(
          sourceDisposer: (source) {
            disposeCounts.update(
              source,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
          },
        );
        final host = _FakeHost<String>();
        controller.openTab(
          tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
          sessionIdentity: const AppSessionIdentity('session-a'),
          title: 'A',
          sourceId: 'source-a',
          source: 'payload-a',
        );
        expect(
          (await controller.detachTabToWindow(
            tabIdentity: const AppWorkspaceTabIdentity('tab-a'),
            targetIdentity: const AppWorkspaceHostIdentity('window-a'),
            host: host,
          )).isSuccess,
          isTrue,
        );

        controller.dispose();
        await Future<void>.delayed(Duration.zero);

        expect(host.disposeCalls, 1);
        expect(disposeCounts['payload-a'], 1);
      },
    );
  });
}

AppWorkspaceTab<String> _tab(
  String tabId,
  String sessionId,
  String sourceId, {
  bool unsaved = false,
}) {
  return AppWorkspaceTab<String>(
    identity: AppWorkspaceTabIdentity(tabId),
    sessionIdentity: AppSessionIdentity(sessionId),
    title: tabId,
    sourceId: sourceId,
    source: 'payload-$tabId',
    hasUnsavedChanges: unsaved,
  );
}

AppTabbedWorkspaceController<String> _controllerWithThreeTabs() {
  return AppTabbedWorkspaceController<String>(
    initialTabs: [
      _tab('tab-a', 'session-a', 'source-a'),
      _tab('tab-b', 'session-b', 'source-b'),
      _tab('tab-c', 'session-c', 'source-c'),
    ],
    selectedTabIdentity: const AppWorkspaceTabIdentity('tab-a'),
  );
}

Future<void> _waitUntil(bool Function() predicate) async {
  for (var attempt = 0; attempt < 20; attempt += 1) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail('Condition did not become true.');
}

final class _FakeHost<T> implements AppWorkspaceWindowHost<T> {
  int openCalls = 0;
  int attachCalls = 0;
  int closeCalls = 0;
  int rollbackCalls = 0;
  int disposeCalls = 0;

  Object? openError;
  Object? attachError;
  Object? closeError;
  Object? rollbackError;
  Object? disposeError;
  bool closeAllowed = true;
  AppWorkspaceHostIdentity? returnedIdentity;
  Completer<void>? openGate;
  Completer<void>? attachGate;
  Completer<void>? closeGate;
  void Function()? onOpen;
  void Function()? onAttach;

  AppWorkspacePendingHostRequest<T>? lastRequest;
  final List<AppWorkspaceCloseReason> closeReasons =
      <AppWorkspaceCloseReason>[];

  @override
  Future<AppWorkspacePendingHost> openPendingHost(
    AppWorkspacePendingHostRequest<T> request,
  ) async {
    openCalls += 1;
    lastRequest = request;
    onOpen?.call();
    final gate = openGate;
    if (gate != null) await gate.future;
    final error = openError;
    if (error != null) throw error;
    return AppWorkspacePendingHost(
      identity: returnedIdentity ?? request.targetIdentity,
      token: Object(),
    );
  }

  @override
  Future<void> attachPendingHost(
    AppWorkspacePendingHost pendingHost,
    AppWorkspacePendingHostRequest<T> request,
  ) async {
    attachCalls += 1;
    onAttach?.call();
    final gate = attachGate;
    if (gate != null) await gate.future;
    final error = attachError;
    if (error != null) throw error;
  }

  @override
  Future<bool> requestCloseHost(
    AppWorkspacePendingHost host,
    AppWorkspaceCloseReason reason,
  ) async {
    closeCalls += 1;
    closeReasons.add(reason);
    final gate = closeGate;
    if (gate != null) await gate.future;
    final error = closeError;
    if (error != null) throw error;
    return closeAllowed;
  }

  @override
  Future<void> rollbackPendingHost(AppWorkspacePendingHost host) async {
    rollbackCalls += 1;
    final error = rollbackError;
    if (error != null) throw error;
  }

  @override
  Future<void> disposeHost(AppWorkspacePendingHost host) async {
    disposeCalls += 1;
    final error = disposeError;
    if (error != null) throw error;
  }
}
