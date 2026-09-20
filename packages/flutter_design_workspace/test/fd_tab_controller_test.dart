import 'package:flutter/widgets.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
import 'package:flutter_test/flutter_test.dart';

FdWorkspaceTab tab(String id) => FdWorkspaceTab(
      id: id,
      title: id.toUpperCase(),
      session: FdBasicTabSession(id: id),
      builder: (_, __) => const SizedBox.shrink(),
    );

void main() {
  test('selects first tab by default', () {
    final controller = FdTabController(tabs: [tab('a'), tab('b')]);
    expect(controller.selectedId, 'a');
  });

  test('rejects duplicate initial ids and invalid selection', () {
    expect(
      () => FdTabController(tabs: [tab('a'), tab('a')]),
      throwsArgumentError,
    );
    expect(
      () => FdTabController(tabs: [tab('a')], selectedId: 'missing'),
      throwsArgumentError,
    );
  });

  test('tab id must match session id in release builds too', () {
    expect(
      () => FdWorkspaceTab(
        id: 'tab',
        title: 'Tab',
        session: FdBasicTabSession(id: 'session'),
        builder: (_, __) => const SizedBox.shrink(),
      ),
      throwsArgumentError,
    );
  });

  test('remove keeps a valid selection', () {
    final controller = FdTabController(
      tabs: [tab('a'), tab('b'), tab('c')],
      selectedId: 'b',
    );

    final removed = controller.remove('b');

    expect(removed?.id, 'b');
    expect(controller.selectedId, 'c');
    expect(controller.tabs.map((item) => item.id), ['a', 'c']);
  });

  test('restore preserves the same durable session', () {
    final controller = FdTabController(tabs: [tab('a'), tab('b')]);
    final detached = controller.remove('b')!;
    final session = detached.session;

    expect(controller.restore(detached, index: 1, select: true), isTrue);

    expect(controller.tabs.map((item) => item.id), ['a', 'b']);
    expect(controller.selectedId, 'b');
    expect(controller.tabs.last.session, same(session));
  });

  test('reservations prevent async duplicate restore races', () {
    final controller = FdTabController(tabs: [tab('a')]);
    expect(controller.reserveId('b'), isTrue);
    expect(() => controller.add(tab('b')), throwsArgumentError);
    expect(controller.restore(tab('b'), consumeReservation: true), isTrue);
    expect(controller.tabs.map((item) => item.id), ['a', 'b']);
  });

  test('reorder uses insertion slots including after last', () {
    final controller = FdTabController(tabs: [tab('a'), tab('b'), tab('c')]);

    controller.reorder('b', 3);
    expect(controller.tabs.map((item) => item.id), ['a', 'c', 'b']);

    controller.reorder('b', 0);
    expect(controller.tabs.map((item) => item.id), ['b', 'a', 'c']);
  });

  test('rejects duplicate tab ids', () {
    final controller = FdTabController(tabs: [tab('a')]);
    expect(() => controller.add(tab('a')), throwsArgumentError);
  });
}
