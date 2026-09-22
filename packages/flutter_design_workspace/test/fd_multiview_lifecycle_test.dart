import 'package:flutter_design_workspace/src/multiview/fd_multiview_lifecycle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('closed lifecycle completes without a late synthetic open marker', () async {
    final registry = FdMultiviewLifecycleRegistry.instance;
    const viewId = 0x6FD1;

    registry.markOpened(viewId);
    final closed = registry.closed(viewId);
    registry.markClosed(viewId);

    await expectLater(closed, completes);
    await expectLater(registry.closed(viewId), completes);
  });
}
