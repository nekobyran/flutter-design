import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
import 'package:flutter_test/flutter_test.dart';

class _Session extends FdTabSession {
  _Session({required super.id});

  int hostMoves = 0;

  @override
  void didMoveHost() {
    hostMoves += 1;
    super.didMoveHost();
  }
}

class _ThrowingSession extends _Session {
  _ThrowingSession({required super.id});

  @override
  void didMoveHost() {
    super.didMoveHost();
    throw StateError('host move notification failed');
  }
}

class _Handle implements FdDetachedWindowHandle {
  _Handle(this.id, {this.allowClose = true, this.autoClose = true});

  @override
  final int id;

  bool allowClose;
  bool autoClose;
  int closeRequests = 0;
  final Completer<void> _closed = Completer<void>();

  @override
  Future<void> get closed => _closed.future;

  @override
  Future<bool> requestClose() async {
    closeRequests += 1;
    if (!allowClose) return false;
    if (autoClose) completeClosed();
    return true;
  }

  void completeClosed() {
    if (!_closed.isCompleted) _closed.complete();
  }
}

class _Backend implements FdTabTearOffBackend {
  _Backend(this.opener);

  final Future<FdDetachedWindowHandle?> Function(FdDetachedTabHost host) opener;
  bool? hostAttachedDuringOpen;

  @override
  Future<FdDetachedWindowHandle?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required FdDetachedTabHost host,
    required Offset globalPosition,
    required FdDetachedTabWindowBuilder windowBuilder,
  }) {
    hostAttachedDuringOpen = host.isAttached;
    return opener(host);
  }
}

FdWorkspaceTab _tab(
  String id,
  _Session session, {
  bool canClose = true,
}) =>
    FdWorkspaceTab(
      id: id,
      title: id,
      session: session,
      canClose: canClose,
      builder: (_, __) => const SizedBox.shrink(),
    );

Future<BuildContext> _pumpContext(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(
        builder: (value) {
          context = value;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return context;
}

void main() {
  testWidgets('failed tear-off leaves source ownership unchanged', (tester) async {
    final context = await _pumpContext(tester);
    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final coordinator = FdTabTransferCoordinator();
    final backend = _Backend((_) async => null);

    final result = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );

    expect(result, isNull);
    expect(backend.hostAttachedDuringOpen, isFalse);
    expect(source.tabs.single.id, 'a');
    expect(coordinator.detached, isEmpty);
    expect(session.hostMoves, 0);
  });

  testWidgets('tear-off attaches session only after source commit', (tester) async {
    final context = await _pumpContext(tester);
    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final handle = _Handle(42);
    final backend = _Backend((_) async => handle);
    final coordinator = FdTabTransferCoordinator();

    final record = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );

    expect(backend.hostAttachedDuringOpen, isFalse);
    expect(record?.host.isAttached, isTrue);
    expect(record?.host.tab?.session, same(session));
    expect(source.tabs, isEmpty);
    expect(
      () => source.add(_tab('a', _Session(id: 'a'))),
      throwsArgumentError,
    );
    expect(session.hostMoves, 1);
  });

  testWidgets('same-id replacement during open is not removed', (tester) async {
    final context = await _pumpContext(tester);
    final originalSession = _Session(id: 'a');
    final replacementSession = _Session(id: 'a');
    final original = _tab('a', originalSession);
    final source = FdTabController(tabs: [original]);
    final handle = _Handle(42);
    final gate = Completer<FdDetachedWindowHandle?>();
    final backend = _Backend((_) => gate.future);
    final coordinator = FdTabTransferCoordinator();

    final detachFuture = coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );

    expect(source.removeExact(original), same(original));
    final replacement = _tab('a', replacementSession);
    source.add(replacement);
    gate.complete(handle);

    expect(await detachFuture, isNull);
    expect(source.tabs.single, same(replacement));
    expect(source.tabs.single.session, same(replacementSession));
    expect(handle.closeRequests, 1);
    expect(coordinator.detached, isEmpty);
  });

  testWidgets(
    'source id is reserved before removal listeners observe transfer',
    (tester) async {
      final context = await _pumpContext(tester);
      final session = _Session(id: 'a');
      final replacementSession = _Session(id: 'a');
      final source = FdTabController(tabs: [_tab('a', session)]);
      final handle = _Handle(42);
      final backend = _Backend((_) async => handle);
      final coordinator = FdTabTransferCoordinator();
      var replacementBlocked = false;

      source.addListener(() {
        if (source.containsId('a')) return;
        try {
          source.add(_tab('a', replacementSession));
        } on ArgumentError {
          replacementBlocked = true;
        }
      });

      final record = await coordinator.detach(
        parentContext: context,
        source: source,
        tabId: 'a',
        globalPosition: Offset.zero,
        backend: backend,
        windowBuilder: (_, host) => const SizedBox.shrink(),
      );

      expect(record, isNotNull);
      expect(replacementBlocked, isTrue);
      expect(source.tabs, isEmpty);
      expect(source.isIdReserved('a'), isTrue);
      expect(record?.tab.session, same(session));
      expect(coordinator.release('a', disposeSession: true), isTrue);
    },
  );

  testWidgets(
    'host move notification failure never rolls back committed ownership',
    (tester) async {
      final context = await _pumpContext(tester);
      final session = _ThrowingSession(id: 'a');
      final source = FdTabController(tabs: [_tab('a', session)]);
      final handle = _Handle(42);
      final backend = _Backend((_) async => handle);
      final coordinator = FdTabTransferCoordinator();
      final previousOnError = FlutterError.onError;
      final reported = <Object>[];
      FlutterError.onError = (details) => reported.add(details.exception);
      addTearDown(() => FlutterError.onError = previousOnError);

      final record = await coordinator.detach(
        parentContext: context,
        source: source,
        tabId: 'a',
        globalPosition: Offset.zero,
        backend: backend,
        windowBuilder: (_, host) => const SizedBox.shrink(),
      );

      expect(record, isNotNull);
      expect(source.tabs, isEmpty);
      expect(coordinator.recordFor('a'), same(record));
      expect(reported.single, isA<StateError>());

      reported.clear();
      expect(await coordinator.reattach('a'), isTrue);
      expect(source.tabs.single.session, same(session));
      expect(coordinator.detached, isEmpty);
      expect(reported.single, isA<StateError>());
    },
  );

  testWidgets('reattach waits for actual native closure', (tester) async {
    final context = await _pumpContext(tester);
    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final handle = _Handle(42, autoClose: false);
    final backend = _Backend((_) async => handle);
    final coordinator = FdTabTransferCoordinator(
      closeTimeout: const Duration(seconds: 30),
    );

    final record = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );
    expect(record?.host.isAttached, isTrue);

    final reattachFuture = coordinator.reattach('a');
    await Future<void>.delayed(Duration.zero);

    expect(handle.closeRequests, 1);
    expect(source.tabs, isEmpty);
    expect(record?.host.isAttached, isFalse);

    handle.completeClosed();
    expect(await reattachFuture, isTrue);
    expect(source.tabs.single.session, same(session));
    expect(session.hostMoves, 2);
    expect(coordinator.detached, isEmpty);
  });

  testWidgets(
    'accepted reattach waits past cleanup timeout for actual close',
    (tester) async {
      final context = await _pumpContext(tester);
      final session = _Session(id: 'a');
      final source = FdTabController(tabs: [_tab('a', session)]);
      final handle = _Handle(42, autoClose: false);
      final backend = _Backend((_) async => handle);
      final coordinator = FdTabTransferCoordinator(
        closeTimeout: const Duration(milliseconds: 1),
      );

      final record = await coordinator.detach(
        parentContext: context,
        source: source,
        tabId: 'a',
        globalPosition: Offset.zero,
        backend: backend,
        windowBuilder: (_, host) => const SizedBox.shrink(),
      );

      var completed = false;
      final future = coordinator.reattach('a').then((value) {
        completed = true;
        return value;
      });
      await tester.pump(const Duration(milliseconds: 10));

      expect(completed, isFalse);
      expect(source.tabs, isEmpty);
      expect(record?.host.isAttached, isFalse);

      handle.completeClosed();
      expect(await future, isTrue);
      expect(source.tabs.single.session, same(session));
    },
  );

  testWidgets('duplicate target keeps detached ownership unchanged', (tester) async {
    final context = await _pumpContext(tester);
    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final handle = _Handle(42);
    final backend = _Backend((_) async => handle);
    final coordinator = FdTabTransferCoordinator();

    final record = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );
    final target = FdTabController(tabs: [_tab('a', _Session(id: 'a'))]);

    expect(await coordinator.reattach('a', target: target), isFalse);
    expect(handle.closeRequests, 0);
    expect(record?.host.isAttached, isTrue);
    expect(coordinator.recordFor('a'), same(record));
  });

  testWidgets('prevented close restores detached host', (tester) async {
    final context = await _pumpContext(tester);
    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final handle = _Handle(42, allowClose: false);
    final backend = _Backend((_) async => handle);
    final coordinator = FdTabTransferCoordinator();

    final record = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );

    expect(await coordinator.reattach('a'), isFalse);
    expect(record?.host.isAttached, isTrue);
    expect(source.tabs, isEmpty);
    expect(coordinator.recordFor('a'), same(record));
  });

  testWidgets('manual native close releases record through callback', (tester) async {
    final context = await _pumpContext(tester);
    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final handle = _Handle(42, autoClose: false);
    final backend = _Backend((_) async => handle);
    FdWorkspaceTab? closedTab;
    final coordinator = FdTabTransferCoordinator(
      onDetachedTabClosed: (tab) => closedTab = tab,
    );

    final record = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, host) => const SizedBox.shrink(),
    );

    handle.completeClosed();
    await Future<void>.delayed(Duration.zero);

    expect(record?.host.isAttached, isFalse);
    expect(coordinator.detached, isEmpty);
    expect(closedTab?.session, same(session));

    source.add(_tab('a', _Session(id: 'a')));
    expect(source.tabs.single.id, 'a');
  });

  testWidgets(
    'forced native close restores a non-closable detached tab',
    (tester) async {
      final context = await _pumpContext(tester);
      final session = _Session(id: 'a');
      final source = FdTabController(
        tabs: [_tab('a', session, canClose: false)],
      );
      final handle = _Handle(42, autoClose: false);
      final backend = _Backend((_) async => handle);
      FdWorkspaceTab? closedTab;
      final coordinator = FdTabTransferCoordinator(
        onDetachedTabClosed: (tab) => closedTab = tab,
      );

      final record = await coordinator.detach(
        parentContext: context,
        source: source,
        tabId: 'a',
        globalPosition: Offset.zero,
        backend: backend,
        windowBuilder: (_, host) => const SizedBox.shrink(),
      );

      expect(source.tabs, isEmpty);
      expect(record?.host.isAttached, isTrue);

      handle.completeClosed();
      await Future<void>.delayed(Duration.zero);

      expect(coordinator.detached, isEmpty);
      expect(record?.host.isAttached, isFalse);
      expect(source.tabs.single.session, same(session));
      expect(source.tabs.single.canClose, isFalse);
      expect(session.hostMoves, 2);
      expect(closedTab, isNull);
    },
  );
  testWidgets(
    'closed reattach restore failure falls back to source',
    (tester) async {
      final context = await _pumpContext(tester);
      final session = _Session(id: 'a');
      final source = FdTabController(tabs: [_tab('a', session)]);
      final target = FdTabController();
      final handle = _Handle(42, autoClose: false);
      final backend = _Backend((_) async => handle);
      final coordinator = FdTabTransferCoordinator(
        closeTimeout: const Duration(seconds: 30),
      );

      final record = await coordinator.detach(
        parentContext: context,
        source: source,
        tabId: 'a',
        globalPosition: Offset.zero,
        backend: backend,
        windowBuilder: (_, host) => const SizedBox.shrink(),
      );
      expect(record?.host.isAttached, isTrue);

      final future = coordinator.reattach('a', target: target);
      await Future<void>.delayed(Duration.zero);
      expect(target.isIdReserved('a'), isTrue);

      // Simulate a hostile consumer breaking the destination reservation after
      // the native close transaction has already been accepted.
      target.releaseIdReservation('a');
      handle.completeClosed();

      expect(await future, isFalse);
      expect(target.tabs, isEmpty);
      expect(source.tabs.single.session, same(session));
      expect(coordinator.detached, isEmpty);
      expect(record?.host.isAttached, isFalse);
      expect(session.hostMoves, 2);
    },
  );


  testWidgets(
    'closeAllDetached clears successfully closed pending windows',
    (tester) async {
      final context = await _pumpContext(tester);
      final originalSession = _Session(id: 'a');
      final replacementSession = _Session(id: 'a');
      final original = _tab('a', originalSession);
      final source = FdTabController(tabs: [original]);
      final handle = _Handle(42, allowClose: false);
      final gate = Completer<FdDetachedWindowHandle?>();
      final backend = _Backend((_) => gate.future);
      final coordinator = FdTabTransferCoordinator();

      final detachFuture = coordinator.detach(
        parentContext: context,
        source: source,
        tabId: 'a',
        globalPosition: Offset.zero,
        backend: backend,
        windowBuilder: (_, host) => const SizedBox.shrink(),
      );

      expect(source.removeExact(original), same(original));
      source.add(_tab('a', replacementSession));
      gate.complete(handle);

      expect(await detachFuture, isNull);
      expect(coordinator.pendingWindowIds, [42]);

      handle.allowClose = true;
      expect(await coordinator.closeAllDetached(), isTrue);
      expect(coordinator.pendingWindowIds, isEmpty);
      expect(source.tabs.single.session, same(replacementSession));
    },
  );


}
