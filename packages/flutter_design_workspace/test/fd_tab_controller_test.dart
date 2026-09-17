import 'package:flutter/widgets.dart';
import 'package:flutter_design_workspace/flutter_design_workspace.dart';
import 'package:flutter_test/flutter_test.dart';

FdWorkspaceTab tab(String id) => FdWorkspaceTab(
      id: id,
      title: id.toUpperCase(),
      builder: (_) => const SizedBox.shrink(),
    );

void main() {
  test('selects first tab by default', () {
    final controller = FdTabController(tabs: [tab('a'), tab('b')]);
    expect(controller.selectedId, 'a');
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

  test('restore preserves tab identity and can reselect it', () {
    final controller = FdTabController(tabs: [tab('a'), tab('b')]);
    final detached = controller.remove('b')!;

    controller.restore(detached, index: 1, select: true);

    expect(controller.tabs.map((item) => item.id), ['a', 'b']);
    expect(controller.selectedId, 'b');
  });

  test('rejects duplicate tab ids', () {
    final controller = FdTabController(tabs: [tab('a')]);
    expect(() => controller.add(tab('a')), throwsArgumentError);
  });
}
