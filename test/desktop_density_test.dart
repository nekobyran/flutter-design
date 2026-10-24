import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/widgets/adaptive_action_menu.dart';
import 'package:flutter_design/src/shared/widgets/app_master_detail_pane_header.dart';
import 'package:flutter_design/src/theme/app_ui_tokens.dart';
import 'package:flutter_design/src/theme/app_theme.dart';

const Color _seedColor = Color(0xFF6750A4);

const List<TargetPlatform> _desktopPlatforms = <TargetPlatform>[
  TargetPlatform.windows,
  TargetPlatform.linux,
  TargetPlatform.macOS,
];

const List<TargetPlatform> _touchPlatforms = <TargetPlatform>[
  TargetPlatform.android,
  TargetPlatform.iOS,
  TargetPlatform.fuchsia,
];

void main() {
  setUp(() {
    debugDefaultTargetPlatformOverride = null;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('desktop controls use the compact 13dp working type scale', () {
    for (final platform in _desktopPlatforms) {
      debugDefaultTargetPlatformOverride = platform;

      for (final brightness in Brightness.values) {
        final theme = AppTheme.create(
          seedColor: _seedColor,
          brightness: brightness,
        );
        expect(
          theme.visualDensity,
          VisualDensity.compact,
          reason: '$platform must tighten control metrics',
        );

        // The theme itself must carry the desktop ramp. Typography geometry
        // alone is merged under the text theme by ThemeData.localize, so a
        // regression here would leave Material's 14/16dp defaults in place.
        expect(theme.textTheme.bodyMedium?.fontSize, 13);
        expect(theme.textTheme.bodyMedium?.height, 18 / 13);
        expect(theme.textTheme.bodyLarge?.fontSize, 14);
        expect(theme.textTheme.bodyLarge?.height, 20 / 14);
        expect(theme.textTheme.bodySmall?.fontSize, 12);
        expect(theme.textTheme.bodySmall?.height, 16 / 12);
        expect(theme.textTheme.titleMedium?.fontSize, 13);
        expect(theme.textTheme.titleSmall?.fontSize, 13);
        expect(theme.textTheme.labelLarge?.fontSize, 13);
        expect(theme.textTheme.labelMedium?.fontSize, 12);
        expect(theme.textTheme.labelSmall?.fontSize, 12);
        expect(theme.textTheme.titleLarge?.fontSize, 18);
        expect(theme.textTheme.titleLarge?.height, 24 / 18);

        for (final category in ScriptCategory.values) {
          final localized = ThemeData.localize(
            theme,
            theme.typography.geometryThemeFor(category),
          );
          expect(
            localized.textTheme.bodyMedium?.fontSize,
            13,
            reason: '$platform $category keeps the compact body size',
          );
          expect(
            localized.textTheme.titleLarge?.fontSize,
            18,
            reason: '$platform $category keeps the section title size',
          );
          expect(
            localized.textTheme.labelSmall?.fontSize,
            12,
            reason: '$platform $category keeps the auxiliary size',
          );
        }
      }
    }
  });

  test('desktop themes keep brightness-appropriate text colors', () {
    for (final platform in _desktopPlatforms) {
      debugDefaultTargetPlatformOverride = platform;

      for (final brightness in Brightness.values) {
        final theme = AppTheme.create(
          seedColor: _seedColor,
          brightness: brightness,
        );
        final localized = ThemeData.localize(
          theme,
          theme.typography.geometryThemeFor(ScriptCategory.englishLike),
        );

        expect(
          localized.textTheme.bodyMedium?.color,
          theme.colorScheme.onSurface,
          reason: '$platform $brightness body text must stay readable',
        );
        expect(
          localized.textTheme.labelLarge?.color,
          theme.colorScheme.onSurface,
          reason: '$platform $brightness label text must stay readable',
        );
      }
    }
  });

  test('web desktop UA gets desktop density while mobile UA does not', () {
    const desktopUa =
        'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
        'AppleWebKit/537.36 Chrome/140.0 Safari/537.36';
    const mobileUa =
        'Mozilla/5.0 (Linux; Android 15; Pixel 9) '
        'AppleWebKit/537.36 Chrome/140.0 Mobile Safari/537.36';

    expect(
      AppTheme.usesDesktopDensity(
        isWeb: true,
        platform: TargetPlatform.android,
        webUserAgent: desktopUa,
      ),
      isTrue,
    );
    expect(
      AppTheme.usesDesktopDensity(
        isWeb: true,
        platform: TargetPlatform.windows,
        webUserAgent: mobileUa,
      ),
      isFalse,
    );
  });
  test('touch platforms keep standard density and the default text theme', () {
    for (final platform in _touchPlatforms) {
      debugDefaultTargetPlatformOverride = platform;
      final theme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
      );
      final geometry = Typography.material2021(
        platform: platform,
        colorScheme: theme.colorScheme,
      ).englishLike;
      final localized = ThemeData.localize(
        theme,
        theme.typography.geometryThemeFor(ScriptCategory.englishLike),
      );

      expect(theme.visualDensity, VisualDensity.standard);
      expect(
        localized.textTheme.bodyMedium?.fontSize,
        geometry.bodyMedium?.fontSize,
        reason: '$platform must keep the default type geometry',
      );
      expect(
        localized.textTheme.titleLarge?.fontSize,
        geometry.titleLarge?.fontSize,
        reason: '$platform must keep the default title geometry',
      );
    }
  });

  testWidgets('desktop controls render at compact geometry ~32dp', (
    tester,
  ) async {
    final theme = AppTheme.create(
      seedColor: _seedColor,
      brightness: Brightness.light,
      platform: TargetPlatform.windows,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Column(
            children: [
              FilledButton(
                key: const ValueKey('filled-btn'),
                onPressed: () {},
                child: const Text('保存'),
              ),
              ElevatedButton(
                key: const ValueKey('elevated-btn'),
                onPressed: () {},
                child: const Text('新建'),
              ),
              OutlinedButton(
                key: const ValueKey('outlined-btn'),
                onPressed: () {},
                child: const Text('边框'),
              ),
              TextButton(
                key: const ValueKey('text-btn'),
                onPressed: () {},
                child: const Text('取消'),
              ),
              IconButton(
                key: const ValueKey('icon-btn'),
                onPressed: () {},
                icon: const Icon(Icons.add, size: 18),
              ),
              const TextField(
                key: ValueKey('input-field'),
                decoration: InputDecoration(hintText: '搜索'),
              ),
              Checkbox(
                key: const ValueKey('checkbox'),
                value: true,
                onChanged: (_) {},
              ),
              // ignore: deprecated_member_use
              Radio<bool>(
                key: const ValueKey('radio'),
                value: true,
                // ignore: deprecated_member_use
                groupValue: true,
                // ignore: deprecated_member_use
                onChanged: (_) {},
              ),
              Switch(
                key: const ValueKey('switch'),
                value: true,
                onChanged: (_) {},
              ),
              const ListTile(key: ValueKey('list-tile'), title: Text('项目设置')),
              const AppMasterDetailPaneHeader(
                key: ValueKey('pane-header-title-only'),
                title: '标题栏',
              ),
              const AppMasterDetailPaneHeader(
                key: ValueKey('pane-header-with-subtitle'),
                title: '标题栏',
                subtitle: '副标题说明文字',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final filledSize = tester.getSize(find.byKey(const ValueKey('filled-btn')));
    final elevatedSize = tester.getSize(
      find.byKey(const ValueKey('elevated-btn')),
    );
    final outlinedSize = tester.getSize(
      find.byKey(const ValueKey('outlined-btn')),
    );
    final textSize = tester.getSize(find.byKey(const ValueKey('text-btn')));
    final iconSize = tester.getSize(find.byKey(const ValueKey('icon-btn')));
    final inputSize = tester.getSize(find.byKey(const ValueKey('input-field')));
    final checkSize = tester.getSize(find.byKey(const ValueKey('checkbox')));
    final radioSize = tester.getSize(find.byKey(const ValueKey('radio')));
    final switchSize = tester.getSize(find.byKey(const ValueKey('switch')));
    final listTileSize = tester.getSize(
      find.byKey(const ValueKey('list-tile')),
    );
    final headerSingleSize = tester.getSize(
      find.byKey(const ValueKey('pane-header-title-only')),
    );
    final headerSubSize = tester.getSize(
      find.byKey(const ValueKey('pane-header-with-subtitle')),
    );

    expect(filledSize.height, 32.0);
    expect(elevatedSize.height, 32.0);
    expect(outlinedSize.height, 32.0);
    expect(textSize.height, 32.0);
    expect(iconSize.height, 32.0);
    expect(iconSize.width, 32.0);
    expect(inputSize.height, 32.0);
    expect(checkSize.height, 32.0);
    expect(radioSize.height, 32.0);
    expect(switchSize.height, lessThanOrEqualTo(40.0));
    expect(listTileSize.height, AppUiTokens.desktopItemMinHeight);
    expect(headerSingleSize.height, AppUiTokens.desktopPaneHeaderHeight);
    expect(headerSubSize.height, AppUiTokens.desktopPaneHeaderSubtitleHeight);
  });

  testWidgets(
    'mobile touch platforms keep standard touch target sizes >= 40dp',
    (tester) async {
      final theme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
        platform: TargetPlatform.android,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Column(
              children: [
                FilledButton(
                  key: const ValueKey('mobile-filled'),
                  onPressed: () {},
                  child: const Text('保存'),
                ),
                IconButton(
                  key: const ValueKey('mobile-icon'),
                  onPressed: () {},
                  icon: const Icon(Icons.add),
                ),
                const ListTile(
                  key: ValueKey('mobile-tile'),
                  title: Text('列表项'),
                ),
                const AppMasterDetailPaneHeader(
                  key: ValueKey('mobile-header'),
                  title: '移动标题',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final filledSize = tester.getSize(
        find.byKey(const ValueKey('mobile-filled')),
      );
      final iconSize = tester.getSize(
        find.byKey(const ValueKey('mobile-icon')),
      );
      final tileSize = tester.getSize(
        find.byKey(const ValueKey('mobile-tile')),
      );
      final headerSize = tester.getSize(
        find.byKey(const ValueKey('mobile-header')),
      );

      expect(filledSize.height, greaterThanOrEqualTo(40.0));
      expect(iconSize.height, greaterThanOrEqualTo(40.0));
      expect(tileSize.height, greaterThanOrEqualTo(48.0));
      expect(headerSize.height, greaterThanOrEqualTo(72.0));
    },
  );

  testWidgets(
    'desktop controls expand naturally under large text scaling without clipping',
    (tester) async {
      final theme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
        platform: TargetPlatform.windows,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2.25)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  FilledButton(
                    key: const ValueKey('large-filled'),
                    onPressed: () {},
                    child: const Text('超大文字按钮测试'),
                  ),
                  const TextField(
                    key: ValueKey('large-input'),
                    decoration: InputDecoration(hintText: '输入大文字'),
                  ),
                  const ListTile(
                    key: ValueKey('large-tile'),
                    title: Text('超大行文字列表'),
                  ),
                  const AppMasterDetailPaneHeader(
                    key: ValueKey('large-header'),
                    title: '超大标题文字',
                    subtitle: '超大副标题文字自然换行增长',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final filledSize = tester.getSize(
        find.byKey(const ValueKey('large-filled')),
      );
      final inputSize = tester.getSize(
        find.byKey(const ValueKey('large-input')),
      );
      final tileSize = tester.getSize(find.byKey(const ValueKey('large-tile')));
      final headerSize = tester.getSize(
        find.byKey(const ValueKey('large-header')),
      );

      expect(filledSize.height, greaterThan(32.0));
      expect(inputSize.height, greaterThan(32.0));
      expect(tileSize.height, greaterThan(32.0));
      expect(headerSize.height, greaterThan(56.0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'adaptive action menu metrics provide compact row height on desktop',
    (tester) async {
      final desktopTheme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
        platform: TargetPlatform.windows,
      );
      final mobileTheme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
        platform: TargetPlatform.android,
      );

      late AppActionMenuMetrics desktopMetrics;
      late AppActionMenuMetrics mobileMetrics;

      await tester.pumpWidget(
        MaterialApp(
          theme: desktopTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                desktopMetrics = AppActionMenuMetrics.resolve(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        MaterialApp(
          theme: mobileTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                mobileMetrics = AppActionMenuMetrics.resolve(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(desktopMetrics.rowHeight, 32.0);
      expect(desktopMetrics.horizontalPadding, 12.0);
      expect(desktopMetrics.verticalPadding, 4.0);

      expect(mobileMetrics.rowHeight, greaterThanOrEqualTo(36.0));
      expect(
        mobileMetrics.horizontalPadding,
        greaterThan(desktopMetrics.horizontalPadding),
      );
    },
  );
}
