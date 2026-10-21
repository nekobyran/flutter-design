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

  testWidgets('settings page 2 category bar reveals native acrylic', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            AppAcrylicMaterial(visible: true, child: child!),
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

    final barSurface = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(AppCategoryBar),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(barSurface.color, Colors.transparent);
    await tester.tap(find.text('动效'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-settings-category-content-1')),
      findsOneWidget,
    );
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

  testWidgets('settings page 2 switch thumbs follow value and disabled state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.create(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
        home: const Scaffold(body: _SwitchSettingsHost()),
      ),
    );
    await tester.pumpAndSettle();

    final toggleTile = find.byKey(const ValueKey('settings-switch-toggle'));
    final lockedTile = find.byKey(const ValueKey('settings-switch-locked'));
    expect(tester.widget<SwitchListTile>(toggleTile).value, isFalse);
    expect(tester.widget<SwitchListTile>(lockedTile).onChanged, isNull);
    expect(_thumbIcon(tester, toggleTile).icon, Icons.close_rounded);
    expect(_thumbIcon(tester, lockedTile).icon, Icons.close_rounded);

    await tester.tap(
      find.descendant(of: toggleTile, matching: find.text('启用')),
    );
    // Drive the switch's own toggle animation frame by frame instead of
    // settling: the thumb must reach the checked glyph on its normal curve.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.widget<SwitchListTile>(toggleTile).value, isTrue);
    expect(_thumbIcon(tester, toggleTile).icon, Icons.check_rounded);

    expect(tester.widget<SwitchListTile>(lockedTile).value, isFalse);
    await tester.tap(
      find.descendant(of: lockedTile, matching: find.text('禁用')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<SwitchListTile>(lockedTile).value, isFalse);
    expect(_thumbIcon(tester, lockedTile).icon, Icons.close_rounded);

    expect(tester.takeException(), isNull);
  });
}

/// The SDK paints thumb icons directly; they are not Icon descendants.
/// Resolve the shared theme from the mounted switch's actual state.
Icon _thumbIcon(WidgetTester tester, Finder tile) {
  final finder = find.descendant(of: tile, matching: find.byType(Switch));
  final control = tester.widget<Switch>(finder);
  return SwitchTheme.of(tester.element(finder)).thumbIcon!.resolve({
    if (control.value) WidgetState.selected,
    if (control.onChanged == null) WidgetState.disabled,
  })!;
}

/// Hosts two settings switches: one user-controlled, one disabled.
class _SwitchSettingsHost extends StatefulWidget {
  const _SwitchSettingsHost();

  @override
  State<_SwitchSettingsHost> createState() => _SwitchSettingsHostState();
}

class _SwitchSettingsHostState extends State<_SwitchSettingsHost> {
  bool _enabled = false;

  @override
  Widget build(BuildContext context) {
    return AppSettingsPage(
      categories: [
        AppSettingsCategory(
          label: '开关',
          sections: [
            AppSettingsSection(
              title: '开关状态',
              children: [
                SwitchListTile(
                  key: const ValueKey('settings-switch-toggle'),
                  title: const Text('启用'),
                  value: _enabled,
                  onChanged: (value) => setState(() => _enabled = value),
                ),
                SwitchListTile(
                  key: const ValueKey('settings-switch-locked'),
                  title: const Text('禁用'),
                  value: false,
                  onChanged: null,
                ),
              ],
            ),
          ],
        ),
      ],
      onSave: () {},
      onRestoreDefaults: () {},
    );
  }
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
