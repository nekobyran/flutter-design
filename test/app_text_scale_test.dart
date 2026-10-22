import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_design/src/pages/settings/settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NonlinearScaler extends TextScaler {
  const _NonlinearScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 16 ? fontSize * 1.8 : 28.8 + (fontSize - 16) * 1.2;

  @override
  double get textScaleFactor => 1.8;
}

class _MemoryPreferences extends Fake implements SharedPreferencesAsync {
  final values = <String, double>{};

  @override
  Future<double?> getDouble(String key) async => values[key];

  @override
  Future<void> setDouble(String key, double value) async => values[key] = value;
}

class _ScriptLocalizations extends DefaultMaterialLocalizations {
  const _ScriptLocalizations(this.category);

  final ScriptCategory category;

  @override
  ScriptCategory get scriptCategory => category;
}

class _ScriptDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _ScriptDelegate(this.category);

  final ScriptCategory category;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(_ScriptLocalizations(category));

  @override
  bool shouldReload(_ScriptDelegate old) => old.category != category;
}

void main() {
  test(
    'system nonlinear scaling is retained and app scale is applied once',
    () {
      const system = _NonlinearScaler();
      expect(AppTextScale.resolveScaler(system, 1), same(system));
      final app = AppTextScale.resolveScaler(system, 1.25);
      final nested = AppTextScale.resolveScaler(app, 1.25);
      for (final size in [12.0, 14.0, 24.0, 48.0]) {
        expect(app.scale(size), closeTo(system.scale(size) * 1.25, .001));
        expect(nested.scale(size), app.scale(size));
      }
      expect(AppTextScale.resolveScaler(app, 1), same(system));
    },
  );

  test(
    'preview does not write; committed preference loads and resets',
    () async {
      final store = _MemoryPreferences();
      final preferences = AppTextScalePreferences(preferences: store);
      final restarted = AppTextScalePreferences(preferences: store);
      addTearDown(preferences.dispose);
      addTearDown(restarted.dispose);
      preferences.preview(1.5);
      expect(store.values, isEmpty);
      await preferences.save(1.5);
      await restarted.load();
      expect(restarted.scale, 1.5);
      await restarted.reset();
      await preferences.load();
      expect(preferences.scale, 1);
    },
  );

  for (final dpi in [1.0, 1.25, 1.5, 2.0]) {
    testWidgets('DPR $dpi does not multiply the global text preference', (
      tester,
    ) async {
      tester.view.devicePixelRatio = dpi;
      tester.view.physicalSize = Size(1000 * dpi, 760 * dpi);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      late MediaQueryData observed;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: Colors.blue,
            brightness: Brightness.light,
            platform: TargetPlatform.windows,
          ),
          builder: (context, child) => AppTextScale(scale: 1.5, child: child!),
          home: Builder(
            builder: (context) {
              observed = MediaQuery.of(context);
              return Text(
                '全局文字 / Desktop',
                style: Theme.of(context).textTheme.bodyMedium,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(observed.size, const Size(1000, 760));
      expect(observed.devicePixelRatio, dpi);
      expect(observed.textScaler.scale(14), 31.5);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final category in ScriptCategory.values) {
    testWidgets('desktop $category localization retains readable roles', (
      tester,
    ) async {
      late TextTheme observed;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: [_ScriptDelegate(category)],
          theme: AppTheme.create(
            seedColor: Colors.blue,
            brightness: Brightness.light,
            platform: TargetPlatform.windows,
            windowsFontFallback: true,
          ),
          home: Builder(
            builder: (context) {
              observed = Theme.of(context).textTheme;
              return Text('桌面中文排版', style: observed.bodyMedium);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(observed.bodyMedium!.fontSize, 14);
      expect(observed.bodySmall!.fontSize, 12);
      expect(observed.titleLarge!.fontSize, 18);
      expect(observed.titleLarge!.height, 24 / 18);
      expect(observed.titleLarge!.fontWeight, FontWeight.w600);
      expect(observed.bodyMedium!.fontFamily, 'Segoe UI');
      expect(observed.bodyMedium!.letterSpacing, 0);
      expect(
        observed.bodyMedium!.fontFamilyFallback,
        contains('Microsoft YaHei UI'),
      );
      expect(observed.bodyMedium!.height, 20 / 14);
      expect(tester.takeException(), isNull);
    });
  }

  for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
    testWidgets('$platform root text scope follows desktop preference policy', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      final preferences = AppTextScalePreferences()..preview(1.5);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        preferences.dispose();
        debugDefaultTargetPlatformOverride = null;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await tester.pumpWidget(
        FlutterDesignShowcaseApp(textPreferences: preferences),
      );
      await tester.pumpAndSettle();
      final context = tester.element(
        find.byKey(const ValueKey('control-catalog-grid')),
      );
      expect(
        MediaQuery.textScalerOf(context).scale(14),
        platform == TargetPlatform.windows ? 31.5 : 21,
      );
      final problem = tester.takeException();
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
      expect(problem, isNull);
    });
  }

  testWidgets('settings global text slider commits and restores preference', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    final preferences = AppTextScalePreferences(
      preferences: _MemoryPreferences(),
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      preferences.dispose();
      debugDefaultTargetPlatformOverride = null;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsPage(
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
            textPreferences: preferences,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final slider = find.byKey(const ValueKey('app-text-scale-slider'));
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    await tester.drag(slider, const Offset(1000, 0));
    await tester.pumpAndSettle();
    expect(preferences.scale, 1.5);
    expect(find.text('150%'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('app-text-scale-reset')));
    await tester.pumpAndSettle();
    expect(preferences.scale, 1);
    expect(find.text('100%'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });
}
