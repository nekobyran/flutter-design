import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets('public settings page exposes tabs, save, and restore', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var saveCount = 0;
    var restoreCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsPage(
            categories: const [
              AppSettingsCategory(
                label: '常规',
                sections: [
                  AppSettingsSection(
                    title: '基础',
                    children: [ListTile(title: Text('常规设置'))],
                  ),
                ],
              ),
              AppSettingsCategory(
                label: '高级',
                sections: [
                  AppSettingsSection(
                    title: '高级选项',
                    children: [ListTile(title: Text('高级设置'))],
                  ),
                ],
              ),
            ],
            onSave: () => saveCount += 1,
            onRestoreDefaults: () => restoreCount += 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('高级'));
    await tester.pumpAndSettle();
    expect(find.text('高级选项'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('app-settings-save')));
    expect(saveCount, 1);

    await tester.tap(
      find.byKey(const ValueKey('app-settings-restore-defaults')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('app-settings-restore-dialog')),
        matching: find.text('恢复默认'),
      ),
    );
    await tester.pumpAndSettle();
    expect(restoreCount, 1);
    expect(tester.takeException(), isNull);
  });
}
