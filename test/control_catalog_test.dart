import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog.dart';
import 'package:flutter_design/src/pages/catalog/control_catalog_page.dart';

void main() {
  Future<void> pumpCatalog(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: ControlCatalogPage()));
    await tester.pumpAndSettle();
  }

  test('media motion and toast controls are registered as owned controls', () {
    const expected = {
      'app-video-player',
      'app-image-viewer-editor',
      'app-text-editor',
      'app-music-player',
      'app-seamless-card',
      'app-dynamic-island-message',
      'app-toast',
    };
    final matches = controlCatalog.where((item) => expected.contains(item.id));
    expect(matches.map((item) => item.id).toSet(), expected);
    expect(matches.every((item) => item.owned), isTrue);
    expect(controlCatalog.length, 37);
    expect(controlCatalog.where((item) => item.owned).length, 22);
  });
  testWidgets('control catalog uses two portrait columns', (tester) async {
    expect(controlCatalog.take(2).map((item) => item.id).toList(), [
      'app-master-detail',
      'app-sidebar-master-detail',
    ]);
    await pumpCatalog(tester, const Size(430, 900));

    expect(find.text('AppFilePicker'), findsOneWidget);
    expect(find.text('AppMoreWaysToOpen'), findsOneWidget);

    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('control-catalog-grid')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
  });

  testWidgets('control catalog uses four landscape columns', (tester) async {
    await pumpCatalog(tester, const Size(900, 430));

    final grid = tester.widget<GridView>(
      find.byKey(const ValueKey('control-catalog-grid')),
    );
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
  });
}
