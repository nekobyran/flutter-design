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

class _Backend implements FdTabTearOffBackend {
  _Backend(this.result);

  final int? result;
  final List<int> closed = <int>[];

  @override
  Future<int?> openDetachedTab({
    required BuildContext parentContext,
    required FdWorkspaceTab tab,
    required Offset globalPosition,
    required FdDetachedTabWindowBuilder windowBuilder,
  }) async => result;

  @override
  Future<void> closeDetachedTab(int windowId) async {
    closed.add(windowId);
  }
}

FdWorkspaceTab _tab(String id, _Session session) => FdWorkspaceTab(
      id: id,
      title: id,
      session: session,
      builder: (_, __) => const SizedBox.shrink(),
    );

void main() {
  testWidgets('failed tear-off leaves source ownership unchanged', (tester) async {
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

    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final coordinator = FdTabTransferCoordinator();

    final result = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: _Backend(null),
      windowBuilder: (_, tab) => tab.builder(context, tab.session),
    );

    expect(result, isNull);
    expect(source.tabs.single.id, 'a');
    expect(coordinator.detached, isEmpty);
    expect(session.hostMoves, 0);
  });

  testWidgets('reattach closes the detached view and restores the same session', (
    tester,
  ) async {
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

    final session = _Session(id: 'a');
    final source = FdTabController(tabs: [_tab('a', session)]);
    final coordinator = FdTabTransferCoordinator();
    final backend = _Backend(42);

    final record = await coordinator.detach(
      parentContext: context,
      source: source,
      tabId: 'a',
      globalPosition: Offset.zero,
      backend: backend,
      windowBuilder: (_, tab) => tab.builder(context, tab.session),
    );

    expect(record?.windowId, 42);
    expect(source.tabs, isEmpty);
    expect(record?.tab.session, same(session));
    expect(session.hostMoves, 1);

    expect(await coordinator.reattach('a'), isTrue);
    expect(backend.closed, [42]);
    expect(source.tabs.single.session, same(session));
    expect(session.hostMoves, 2);
    expect(coordinator.detached, isEmpty);
  });
}
