import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/app_sidebar_layout.dart';

void main() {
  test('sidebar width stays viewport-adaptive and bounded', () {
    expect(AppSidebarLayout.resolveSidebarWidth(600), 248);
    expect(AppSidebarLayout.resolveSidebarWidth(1000), 280);
    expect(AppSidebarLayout.resolveSidebarWidth(1528), closeTo(427.84, 0.01));
    expect(AppSidebarLayout.resolveSidebarWidth(2000), 428);
  });

  testWidgets(
    'sidebar uses half-width parallax while content moves a full sidebar width and header stays anchored',
    (tester) async {
      var expanded = false;
      late StateSetter setHostState;

      await tester.binding.setSurfaceSize(const Size(800, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                return AppSidebarLayout(
                  expanded: expanded,
                  sidebarWidth: 240,
                  header: const Row(
                    children: [
                      SizedBox(width: 8),
                      Icon(Icons.arrow_back_rounded, key: ValueKey('back')),
                      SizedBox(width: 12),
                      Text('标题', key: ValueKey('title')),
                    ],
                  ),
                  sidebar: const SizedBox.expand(
                    key: ValueKey('sidebar-child'),
                    child: Text('sidebar'),
                  ),
                  child: const SizedBox.expand(
                    key: ValueKey('content-child'),
                    child: Text('content'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final initialSidebar = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-child')),
      );
      final initialContent = tester.getTopLeft(
        find.byKey(const ValueKey('content-child')),
      );
      final initialBack = tester.getCenter(find.byKey(const ValueKey('back')));
      final initialTitle = tester.getCenter(
        find.byKey(const ValueKey('title')),
      );

      expect(initialSidebar.dx, closeTo(-120, 0.01));
      expect(initialContent.dx, closeTo(0, 0.01));

      setHostState(() => expanded = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));

      final midSidebar = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-child')),
      );
      final midContent = tester.getTopLeft(
        find.byKey(const ValueKey('content-child')),
      );
      expect(midSidebar.dx, greaterThan(initialSidebar.dx));
      expect(midSidebar.dx, lessThan(0));
      expect(midContent.dx, greaterThan(0));
      expect(midContent.dx, lessThan(240));
      expect(tester.getCenter(find.byKey(const ValueKey('back'))), initialBack);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        initialTitle,
      );

      await tester.pumpAndSettle();
      final openSidebar = tester.getTopLeft(
        find.byKey(const ValueKey('sidebar-child')),
      );
      final openContent = tester.getTopLeft(
        find.byKey(const ValueKey('content-child')),
      );
      expect(openSidebar.dx, closeTo(0, 0.01));
      expect(openContent.dx, closeTo(240, 0.01));
      expect(openSidebar.dx - initialSidebar.dx, closeTo(120, 0.01));
      expect(openContent.dx - initialContent.dx, closeTo(240, 0.01));
      expect(tester.getCenter(find.byKey(const ValueKey('back'))), initialBack);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        initialTitle,
      );

      setHostState(() => expanded = false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getCenter(find.byKey(const ValueKey('back'))), initialBack);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        initialTitle,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('sidebar-child'))).dx,
        closeTo(-120, 0.01),
      );
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('content-child'))).dx,
        closeTo(0, 0.01),
      );
    },
  );
}
