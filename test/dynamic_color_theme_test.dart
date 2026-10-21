import 'dart:typed_data';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/app.dart';
import 'package:flutter_design/src/theme/app_theme.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

import 'support/showcase/glass_prewarm.dart';

/// The method channel the `dynamic_color` plugin reads the OS palette from.
///
/// The plugin registers it as an `OptionalMethodChannel`, which uses the
/// default [StandardMethodCodec] — so mocking a plain [MethodChannel] with the
/// standard codec matches production exactly.
const MethodChannel _dynamicColorChannel = MethodChannel(
  'io.material.plugins/dynamic_color',
);

/// The seed the showcase app falls back to when no dynamic color is available.
const Color _seedColor = Color(0xFF6750A4);

/// The exact payload the platform hands back for `getCorePalette`.
///
/// Android's `DynamicColorPlugin.kt` replies with an `IntArray`, which
/// [StandardMessageCodec] encodes as an INT32_LIST and decodes back into an
/// [Int32List] — a genuine `List<int>`. A plain `List<int>` would instead be
/// encoded as a generic list and decode to `List<Object?>`, and the plugin's
/// `CorePalette.fromList(result.toList())` would then throw
/// `_TypeError: type 'List<Object?>' is not a subtype of type 'List<int>'`.
/// So the mock must hand back an [Int32List] to mirror the native reply.
///
/// `CorePalette.asList()` concatenates `CorePalette.size` (5) tonal palettes of
/// `TonalPalette.commonSize` (13) tones each — 65 ARGB ints, the length
/// `CorePalette.fromList` asserts on the plugin side. The values are generated
/// by material_color_utilities itself; nothing here is invented.
Int32List _mockCorePalette() {
  // ignore: deprecated_member_use
  return Int32List.fromList(CorePalette.of(0xFF006C4C).asList());
}

/// Mocks the plugin channel. [methods] records every method the app asked for.
///
/// `setMockMethodCallHandler` decodes the call with [_dynamicColorChannel]'s own
/// codec ([StandardMethodCodec], the one the plugin uses) and encodes the reply
/// the same way, so no codec sniffing is needed.
void _mockDynamicColorChannel({
  List<String>? methods,
  bool withPalette = true,
}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_dynamicColorChannel, (MethodCall call) async {
        methods?.add(call.method);
        if (!withPalette) {
          return null;
        }
        return switch (call.method) {
          'getCorePalette' => _mockCorePalette(),
          'getAccentColor' => 0xFF6750A4,
          _ => null,
        };
      });
}

/// A scheme whose roles deliberately cannot come out of [_seedColor], so any
/// re-derivation from `primary` or harmonization against the seed shows up as a
/// mismatch.
ColorScheme _injectedScheme(Brightness brightness) {
  return ColorScheme.fromSeed(
    seedColor: const Color(0xFF00696D),
    brightness: brightness,
    contrastLevel: 0.5,
  ).copyWith(
    surface: const Color(0xFF0F1216),
    surfaceContainerLowest: const Color(0xFF101418),
    surfaceContainerLow: const Color(0xFF161B20),
    surfaceContainer: const Color(0xFF1A1F24),
    surfaceContainerHigh: const Color(0xFF242A30),
    surfaceContainerHighest: const Color(0xFF2E353B),
    onSurface: const Color(0xFFE1E3E6),
    onSurfaceVariant: const Color(0xFFC1C7CE),
    outline: const Color(0xFF8A9199),
    outlineVariant: const Color(0xFF444B52),
    primary: const Color(0xFF7FD8DC),
    secondaryContainer: const Color(0xFF3A4A4C),
    onSecondaryContainer: const Color(0xFFD6E6E8),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(prewarmShowcaseGlassForWidgetTests);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_dynamicColorChannel, null);
  });

  group('AppTheme.create adopts an injected color scheme verbatim', () {
    for (final brightness in Brightness.values) {
      test('keeps every role of the ${brightness.name} scheme', () {
        final scheme = _injectedScheme(brightness);
        final theme = AppTheme.create(
          seedColor: _seedColor,
          brightness: brightness,
          colorScheme: scheme,
        );

        expect(theme.useMaterial3, isTrue);
        expect(theme.colorScheme, scheme);
        expect(theme.brightness, brightness);

        // Nothing was rebuilt from the seed and nothing was harmonized.
        final seeded = ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: brightness,
        );
        expect(theme.colorScheme.primary, scheme.primary);
        expect(theme.colorScheme.primary, isNot(seeded.primary));
        expect(theme.colorScheme.surface, scheme.surface);
        expect(theme.colorScheme.surface, isNot(seeded.surface));
        expect(
          theme.colorScheme.surfaceContainerLow,
          isNot(seeded.surfaceContainerLow),
        );

        // Surface roles survive, distinct, and fully opaque.
        for (final surface in <Color>[
          scheme.surface,
          scheme.surfaceContainerLowest,
          scheme.surfaceContainerLow,
          scheme.surfaceContainer,
          scheme.surfaceContainerHigh,
          scheme.surfaceContainerHighest,
        ]) {
          expect(surface.a, 1);
        }
        expect(
          scheme.surfaceContainerLowest,
          isNot(scheme.surfaceContainerLow),
        );
        expect(scheme.surfaceContainerLow, isNot(scheme.surfaceContainer));
        expect(scheme.surfaceContainer, isNot(scheme.surfaceContainerHigh));
        expect(
          scheme.surfaceContainerHigh,
          isNot(scheme.surfaceContainerHighest),
        );

        expect(theme.scaffoldBackgroundColor, scheme.surface);
        expect(theme.canvasColor, scheme.surface);
        expect(theme.cardTheme.color, scheme.surfaceContainerLow);
        expect(
          theme.inputDecorationTheme.fillColor,
          scheme.surfaceContainerHighest,
        );
        expect(theme.dialogTheme.backgroundColor, scheme.surfaceContainerHigh);
        expect(theme.popupMenuTheme.color, scheme.surfaceContainerHigh);
        expect(
          theme.dividerTheme.color,
          scheme.outlineVariant.withValues(alpha: .7),
        );
        expect(
          theme.floatingActionButtonTheme.backgroundColor,
          scheme.secondaryContainer,
        );
        expect(
          theme.floatingActionButtonTheme.foregroundColor,
          scheme.onSecondaryContainer,
        );

        final hierarchy = theme.extension<AppSurfaceHierarchy>()!;
        expect(hierarchy.navigationSurface, scheme.surfaceContainerLow);
        expect(hierarchy.navigationOutline, scheme.outlineVariant);
        expect(hierarchy.navigationSelectionSurface, scheme.secondaryContainer);
        expect(
          hierarchy.navigationSelectionForeground,
          scheme.onSecondaryContainer,
        );
        expect(hierarchy.overlaySurface, scheme.surfaceContainerHigh);
        expect(hierarchy.overlaySurfaceHigh, scheme.surfaceContainerHighest);

        expect(
          theme.navigationBarTheme.backgroundColor,
          hierarchy.navigationSurface,
        );
        expect(
          theme.navigationBarTheme.indicatorColor,
          scheme.secondaryContainer,
        );
        expect(
          theme.navigationBarTheme.iconTheme?.resolve(<WidgetState>{
            WidgetState.selected,
          })?.color,
          scheme.onSecondaryContainer,
        );
        expect(
          theme.navigationBarTheme.iconTheme?.resolve(<WidgetState>{})?.color,
          scheme.onSurfaceVariant,
        );
        expect(
          theme.navigationRailTheme.selectedIconTheme?.color,
          scheme.onSecondaryContainer,
        );
        expect(
          theme.navigationRailTheme.unselectedIconTheme?.color,
          scheme.onSurfaceVariant,
        );

        final material = theme.extension<AppMaterialSurfaceTokens>()!;
        expect(material.micaSurface, scheme.surface);
        expect(material.acrylicOverlay, scheme.surfaceContainerLow);
        expect(material.elevatedSurface, scheme.surfaceContainerHigh);
      });
    }

    test('follows the brightness of the injected scheme', () {
      final scheme = _injectedScheme(Brightness.dark);
      final theme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.light,
        colorScheme: scheme,
      );

      expect(theme.brightness, Brightness.dark);
      expect(theme.colorScheme, scheme);
    });

    test('keeps the backdrop alpha scoped to root and navigation tokens', () {
      final scheme = _injectedScheme(Brightness.dark);
      final theme = AppTheme.create(
        seedColor: _seedColor,
        brightness: Brightness.dark,
        colorScheme: scheme,
        transparentWindow: true,
      );

      expect(theme.colorScheme, scheme);
      // The scaffold paints nothing in backdrop mode; the navigation shell's
      // `micaSurface` fill is the main background layer. `canvasColor` is the
      // embedder surface behind the Flutter scene, so it must stay clear too.
      expect(theme.scaffoldBackgroundColor, Colors.transparent);
      expect(theme.canvasColor, Colors.transparent);
      for (final surface in <Color>[
        theme.colorScheme.surface,
        theme.colorScheme.surfaceContainerLowest,
        theme.colorScheme.surfaceContainerLow,
        theme.colorScheme.surfaceContainer,
        theme.colorScheme.surfaceContainerHigh,
        theme.colorScheme.surfaceContainerHighest,
      ]) {
        expect(surface.a, 1, reason: 'Material colors stay opaque');
      }

      final hierarchy = theme.extension<AppSurfaceHierarchy>()!;
      final material = theme.extension<AppMaterialSurfaceTokens>()!;
      expect(material.micaSurface.a, closeTo(.42, .001));
      expect(material.acrylicOverlay.a, closeTo(.58, .001));
      expect(material.elevatedSurface, scheme.surfaceContainerHigh);
      expect(material.elevatedSurface.a, 1);
      expect(hierarchy.navigationSurface.a, closeTo(.72, .001));
      expect(hierarchy.navigationOutline.a, closeTo(.72, .001));
      expect(hierarchy.navigationSelectionSurface, scheme.secondaryContainer);
      expect(hierarchy.navigationSelectionSurface.a, 1);
      expect(hierarchy.overlaySurface, scheme.surfaceContainerHigh);
      expect(hierarchy.overlaySurfaceHigh, scheme.surfaceContainerHighest);
      expect(theme.cardTheme.color?.a, 1);
      expect(theme.inputDecorationTheme.fillColor?.a, 1);
      expect(theme.dialogTheme.backgroundColor?.a, 1);
      expect(theme.popupMenuTheme.color?.a, 1);
    });

    testWidgets('injected scheme drives buttons and selection controls', (
      tester,
    ) async {
      final scheme = _injectedScheme(Brightness.light);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.create(
            seedColor: _seedColor,
            brightness: Brightness.light,
            colorScheme: scheme,
          ),
          home: Scaffold(
            body: Center(
              child: FilledButton(onPressed: () {}, child: const Text('确定')),
            ),
          ),
        ),
      );

      final buttonSurface = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(FilledButton),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(buttonSurface.color, scheme.primary);
      expect(Theme.of(tester.element(find.text('确定'))).colorScheme, scheme);
    });
  });

  group('FlutterDesignShowcaseApp wires the OS palette into both themes', () {
    testWidgets('adopts the dynamic light and dark schemes verbatim', (
      tester,
    ) async {
      final methods = <String>[];
      _mockDynamicColorChannel(methods: methods);

      // What `DynamicColorBuilder` itself derives from the mocked OS palette is
      // the contract: the app must adopt exactly those schemes.
      ColorScheme? probeLight;
      ColorScheme? probeDark;
      await tester.pumpWidget(
        DynamicColorBuilder(
          builder: (lightDynamic, darkDynamic) {
            probeLight = lightDynamic;
            probeDark = darkDynamic;
            return const SizedBox.shrink();
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(methods, contains('getCorePalette'));
      expect(
        probeLight,
        isNotNull,
        reason:
            'the mocked getCorePalette payload (65 ARGB ints) must resolve to '
            'a light scheme',
      );
      expect(probeDark, isNotNull, reason: 'the mocked payload must resolve');

      methods.clear();
      await tester.pumpWidget(const FlutterDesignShowcaseApp());
      await tester.pumpAndSettle();

      expect(
        methods,
        contains('getCorePalette'),
        reason: 'the app root must query the OS palette',
      );

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(app.theme!.colorScheme, probeLight);
      expect(app.darkTheme!.colorScheme, probeDark);

      // The whole role set is preserved, opaque, with alpha only on the scoped
      // root/navigation tokens.
      final light = app.theme!;
      final lightScheme = light.colorScheme;
      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, lightScheme.surface);
      expect(light.canvasColor, lightScheme.surface);
      expect(light.cardTheme.color, lightScheme.surfaceContainerLow);
      expect(
        light.inputDecorationTheme.fillColor,
        lightScheme.surfaceContainerHighest,
      );
      for (final surface in <Color>[
        lightScheme.surface,
        lightScheme.surfaceContainerLowest,
        lightScheme.surfaceContainerLow,
        lightScheme.surfaceContainer,
        lightScheme.surfaceContainerHigh,
        lightScheme.surfaceContainerHighest,
      ]) {
        expect(surface.a, 1);
      }
      final lightHierarchy = light.extension<AppSurfaceHierarchy>()!;
      expect(lightHierarchy.navigationSurface.a, 1);
      expect(lightHierarchy.navigationOutline, lightScheme.outlineVariant);
      expect(
        lightHierarchy.navigationSelectionSurface,
        lightScheme.secondaryContainer,
      );
      expect(
        lightHierarchy.navigationSelectionForeground,
        lightScheme.onSecondaryContainer,
      );
      expect(lightHierarchy.overlaySurface, lightScheme.surfaceContainerHigh);
      expect(
        lightHierarchy.overlaySurfaceHigh,
        lightScheme.surfaceContainerHighest,
      );

      final darkScheme = app.darkTheme!.colorScheme;
      expect(app.darkTheme!.brightness, Brightness.dark);
      expect(darkScheme.surface.a, 1);
      expect(darkScheme.surfaceContainerHighest.a, 1);
    });

    testWidgets('falls back to the seed palette without dynamic color', (
      tester,
    ) async {
      final methods = <String>[];
      _mockDynamicColorChannel(methods: methods, withPalette: false);

      await tester.pumpWidget(const FlutterDesignShowcaseApp());
      await tester.pumpAndSettle();

      expect(methods, contains('getCorePalette'));
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(
        app.theme!.colorScheme,
        ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.light,
        ),
      );
      expect(
        app.darkTheme!.colorScheme,
        ColorScheme.fromSeed(
          seedColor: _seedColor,
          brightness: Brightness.dark,
        ),
      );
      expect(app.theme!.colorScheme.surface.a, 1);
      expect(
        app.theme!.cardTheme.color,
        app.theme!.colorScheme.surfaceContainerLow,
      );
    });
  });
}
