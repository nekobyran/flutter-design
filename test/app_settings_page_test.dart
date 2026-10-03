import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets('settings page 2 switches categories without dividers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsPage(
            categories: _categories,
            onSave: () {},
            onRestoreDefaults: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-settings-category-content-0')),
      findsOneWidget,
    );
    expect(find.text('主题'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);

    final heading = tester.widget<Text>(find.text('主题'));
    final colorScheme = Theme.of(tester.element(find.text('主题'))).colorScheme;
    expect(heading.style?.color, colorScheme.primary);
    expect(heading.style?.fontWeight, FontWeight.w700);

    await tester.tap(find.text('动效'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('app-settings-category-content-1')),
      findsOneWidget,
    );
    expect(find.text('动态效果'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings page 2 saves and confirms restore defaults', (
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
            categories: _categories,
            onSave: () => saveCount += 1,
            onRestoreDefaults: () => restoreCount += 1,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('app-settings-save')));
    expect(saveCount, 1);

    await tester.tap(
      find.byKey(const ValueKey('app-settings-restore-defaults')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-settings-restore-dialog')),
      findsOneWidget,
    );

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(restoreCount, 0);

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

  testWidgets('settings page 2 uses icon actions on compact widths', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppSettingsPage(
            categories: _categories,
            onSave: () {},
            onRestoreDefaults: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('app-settings-save')))
          .tooltip,
      '保存',
    );
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('app-settings-restore-defaults')),
          )
          .tooltip,
      '恢复默认',
    );
    expect(tester.takeException(), isNull);
  });
}

const _categories = <AppSettingsCategory>[
  AppSettingsCategory(
    label: '外观',
    sections: [
      AppSettingsSection(
        title: '主题',
        children: [ListTile(title: Text('跟随系统'))],
      ),
    ],
  ),
  AppSettingsCategory(
    label: '动效',
    sections: [
      AppSettingsSection(
        title: '动态效果',
        children: [ListTile(title: Text('减少动态效果'))],
      ),
    ],
  ),
];
