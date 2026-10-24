import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../shared/platform/app_platform_profile.dart';
import 'app_page_transitions.dart';
import 'app_ui_tokens.dart';

@immutable
class AppMaterialSurfaceTokens
    extends ThemeExtension<AppMaterialSurfaceTokens> {
  const AppMaterialSurfaceTokens({
    required this.acrylicOverlay,
    required this.micaSurface,
    required this.elevatedSurface,
  });

  final Color acrylicOverlay;
  final Color micaSurface;
  final Color elevatedSurface;

  @override
  AppMaterialSurfaceTokens copyWith({
    Color? acrylicOverlay,
    Color? micaSurface,
    Color? elevatedSurface,
  }) => AppMaterialSurfaceTokens(
    acrylicOverlay: acrylicOverlay ?? this.acrylicOverlay,
    micaSurface: micaSurface ?? this.micaSurface,
    elevatedSurface: elevatedSurface ?? this.elevatedSurface,
  );

  @override
  AppMaterialSurfaceTokens lerp(
    covariant AppMaterialSurfaceTokens? other,
    double t,
  ) {
    if (other == null) return this;
    return AppMaterialSurfaceTokens(
      acrylicOverlay: Color.lerp(acrylicOverlay, other.acrylicOverlay, t)!,
      micaSurface: Color.lerp(micaSurface, other.micaSurface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
    );
  }
}

@immutable
class AppSurfaceHierarchy extends ThemeExtension<AppSurfaceHierarchy> {
  const AppSurfaceHierarchy({
    required this.navigationSurface,
    required this.navigationOutline,
    required this.navigationSelectionSurface,
    required this.navigationSelectionForeground,
    required this.overlaySurface,
    required this.overlaySurfaceHigh,
  });

  final Color navigationSurface;
  final Color navigationOutline;
  final Color navigationSelectionSurface;
  final Color navigationSelectionForeground;
  final Color overlaySurface;
  final Color overlaySurfaceHigh;

  @override
  AppSurfaceHierarchy copyWith({
    Color? navigationSurface,
    Color? navigationOutline,
    Color? navigationSelectionSurface,
    Color? navigationSelectionForeground,
    Color? overlaySurface,
    Color? overlaySurfaceHigh,
  }) => AppSurfaceHierarchy(
    navigationSurface: navigationSurface ?? this.navigationSurface,
    navigationOutline: navigationOutline ?? this.navigationOutline,
    navigationSelectionSurface:
        navigationSelectionSurface ?? this.navigationSelectionSurface,
    navigationSelectionForeground:
        navigationSelectionForeground ?? this.navigationSelectionForeground,
    overlaySurface: overlaySurface ?? this.overlaySurface,
    overlaySurfaceHigh: overlaySurfaceHigh ?? this.overlaySurfaceHigh,
  );

  @override
  AppSurfaceHierarchy lerp(covariant AppSurfaceHierarchy? other, double t) {
    if (other == null) return this;
    return AppSurfaceHierarchy(
      navigationSurface: Color.lerp(
        navigationSurface,
        other.navigationSurface,
        t,
      )!,
      navigationOutline: Color.lerp(
        navigationOutline,
        other.navigationOutline,
        t,
      )!,
      navigationSelectionSurface: Color.lerp(
        navigationSelectionSurface,
        other.navigationSelectionSurface,
        t,
      )!,
      navigationSelectionForeground: Color.lerp(
        navigationSelectionForeground,
        other.navigationSelectionForeground,
        t,
      )!,
      overlaySurface: Color.lerp(overlaySurface, other.overlaySurface, t)!,

      overlaySurfaceHigh: Color.lerp(
        overlaySurfaceHigh,
        other.overlaySurfaceHigh,
        t,
      )!,
    );
  }
}

abstract final class AppTheme {
  static const windowsFontFallback = <String>['Microsoft YaHei UI'];

  static TextStyle? _withWindowsFallback(TextStyle? style) {
    return style?.copyWith(
      fontFamily: 'Segoe UI',
      fontFamilyFallback: windowsFontFallback,
    );
  }

  static TextTheme _withWindowsFontFallback(TextTheme textTheme) {
    return textTheme.copyWith(
      displayLarge: _withWindowsFallback(textTheme.displayLarge),
      displayMedium: _withWindowsFallback(textTheme.displayMedium),
      displaySmall: _withWindowsFallback(textTheme.displaySmall),
      headlineLarge: _withWindowsFallback(textTheme.headlineLarge),
      headlineMedium: _withWindowsFallback(textTheme.headlineMedium),
      headlineSmall: _withWindowsFallback(textTheme.headlineSmall),
      titleLarge: _withWindowsFallback(textTheme.titleLarge),
      titleMedium: _withWindowsFallback(textTheme.titleMedium),
      titleSmall: _withWindowsFallback(textTheme.titleSmall),
      bodyLarge: _withWindowsFallback(textTheme.bodyLarge),
      bodyMedium: _withWindowsFallback(textTheme.bodyMedium),
      bodySmall: _withWindowsFallback(textTheme.bodySmall),
      labelLarge: _withWindowsFallback(textTheme.labelLarge),
      labelMedium: _withWindowsFallback(textTheme.labelMedium),
      labelSmall: _withWindowsFallback(textTheme.labelSmall),
    );
  }

  static ThemeData create({
    required Color seedColor,
    required Brightness brightness,
    ColorScheme? colorScheme,
    bool transparentWindow = false,
    bool windowsFontFallback = false,
    TargetPlatform? platform,
  }) {
    // An injected scheme (the OS dynamic palette) is adopted verbatim: roles
    // are not re-derived from the seed and not harmonized against it. Its own
    // brightness wins, because the palette and the ramp must agree.
    final resolvedPlatform = platform ?? defaultTargetPlatform;
    // Backdrop alpha never enters the Material color scheme: an injected
    // dynamic palette must survive verbatim, and a translucent surface role
    // would leak into every widget that reads `colorScheme` -- most visibly
    // into dialogs, sheets and menus, which take their fill from
    // `surfaceContainerHigh`/`surfaceContainerHighest` and must stay opaque.
    // Only the title bar, the navigation surface and the root background may
    // show the desktop; they read the extension tokens below instead.
    final scheme =
        colorScheme ??
        ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness);
    final resolvedBrightness = colorScheme?.brightness ?? brightness;
    final desktop = AppPlatformProfile.usesDesktopLayout(
      platform: resolvedPlatform,
    );
    final materialSurfaceTokens = AppMaterialSurfaceTokens(
      acrylicOverlay: transparentWindow
          ? scheme.surfaceContainerLow.withValues(alpha: .58)
          : scheme.surfaceContainerLow,
      micaSurface: transparentWindow
          ? scheme.surface.withValues(alpha: .42)
          : scheme.surface,
      // Elevated surfaces carry painted content (cards, menus), so they stay
      // fully opaque even behind a transparent window.
      elevatedSurface: scheme.surfaceContainerHigh,
    );
    // In backdrop mode the scaffold layer must paint *nothing*: the window is
    // transparent, the DWM system material sits behind it, and
    // the app's main background layer is the navigation shell's own
    // `micaSurface` fill. Keeping an opaque scaffold here painted over both
    // layers and made the window read as a solid surface. Pushed routes still
    // get an opaque underlay from the page transition. Outside backdrop mode
    // the scaffold stays the opaque scheme surface.
    final rootSurface = transparentWindow ? Colors.transparent : scheme.surface;
    final surfaceHierarchy = AppSurfaceHierarchy(
      navigationSurface: transparentWindow
          ? scheme.surfaceContainerLow.withValues(alpha: .72)
          : materialSurfaceTokens.acrylicOverlay,
      navigationOutline: transparentWindow
          ? scheme.outlineVariant.withValues(alpha: .72)
          : scheme.outlineVariant,
      // Selection surfaces carry the selected label and icon; they stay
      // opaque so contrast survives the backdrop.
      navigationSelectionSurface: desktop
          ? Color.alphaBlend(
              scheme.primary.withValues(
                alpha: resolvedBrightness == Brightness.dark ? .20 : .12,
              ),
              scheme.surface,
            )
          : scheme.secondaryContainer,
      navigationSelectionForeground: desktop
          ? scheme.primary
          : scheme.onSecondaryContainer,
      // Overlay surfaces back menus, dialogs and popups, which always paint
      // over content: they never take backdrop alpha. Backdrop alpha lives
      // in AppMaterialSurfaceTokens and the navigation tokens instead.
      overlaySurface: scheme.surfaceContainerHigh,
      overlaySurfaceHigh: scheme.surfaceContainerHighest,
    );

    final overlayShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    final theme = ThemeData(
      useMaterial3: true,
      platform: resolvedPlatform,
      brightness: resolvedBrightness,
      colorScheme: scheme,
      // A transparent window shows the desktop through the page background.
      // Backdrop alpha is carried by the navigation and material surface
      // tokens, so the root, canvas and app bar surfaces share the same
      // navigation layer instead of each negotiating its own alpha.
      scaffoldBackgroundColor: rootSurface,
      // `canvasColor` is what the Windows embedder surface behind the Flutter
      // scene falls back to, and the default fill of a bare `Material`. In
      // backdrop mode it must stay clear as well: an opaque canvas covered the
      // DWM material exactly like the root scaffold did. Drawers and side
      // sheets that legitimately need a fill read `AppSurfaceHierarchy`
      // instead of relying on this default.
      canvasColor: transparentWindow ? Colors.transparent : scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceHierarchy.navigationSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceHierarchy.navigationSurface,
        indicatorColor: surfaceHierarchy.navigationSelectionSurface,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? surfaceHierarchy.navigationSelectionForeground
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surfaceHierarchy.navigationSurface,
        indicatorColor: surfaceHierarchy.navigationSelectionSurface,
        selectedIconTheme: IconThemeData(
          color: surfaceHierarchy.navigationSelectionForeground,
        ),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: surfaceHierarchy.overlaySurface,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
        // Backdrop mode keeps the modal barrier opaque: it is a functional
        // dimming scrim, not a surface that may show the desktop through it.
        // Without this the transparent `canvasColor` gave the barrier nothing
        // to dim, so a dialog over the backdrop stopped reading as modal at
        // all. `barrierColor` lives on the dialog theme -- `ThemeData` itself
        // has no top-level barrier parameter.
        barrierColor: transparentWindow
            ? scheme.scrim.withValues(alpha: .32)
            : Colors.black54,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: surfaceHierarchy.overlaySurface,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(
            surfaceHierarchy.overlaySurface,
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(overlayShape),
        ),
      ),

      // Modal sheets get the same treatment: their barrier is drawn by
      // `BottomSheetThemeData.modalBarrierColor`, not by the dialog theme.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceHierarchy.overlaySurface,
        surfaceTintColor: Colors.transparent,
        shape: overlayShape,
        modalBackgroundColor: surfaceHierarchy.overlaySurface,
        modalBarrierColor: transparentWindow
            ? scheme.scrim.withValues(alpha: .32)
            : Colors.black54,
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Filled fields must stay opaque: a translucent fill would let the
        // text and the surface behind it bleed through each other.
        fillColor: scheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .7),
        thickness: 1,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.secondaryContainer,
        foregroundColor: scheme.onSecondaryContainer,
      ),
      // Switch thumbs carry a check/cross glyph in the standard settings
      // pages. Only the thumb *icon* is themed: track and thumb colors,
      // disabled semantics and the toggle animation stay owned by Flutter.
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (states) => Icon(
            states.contains(WidgetState.selected)
                ? Icons.check_rounded
                : Icons.close_rounded,
            size: 16,
          ),
        ),
      ),

      extensions: <ThemeExtension<dynamic>>[
        surfaceHierarchy,
        materialSurfaceTokens,
      ],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.windows: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.linux: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.macOS: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.iOS: AppIndependentPageTransitionsBuilder(),
          TargetPlatform.fuchsia: AppIndependentPageTransitionsBuilder(),
        },
      ),
    );
    final typed =
        (windowsFontFallback ||
            (!kIsWeb && resolvedPlatform == TargetPlatform.windows))
        ? theme.copyWith(
            textTheme: _withWindowsFontFallback(theme.textTheme),
            primaryTextTheme: _withWindowsFontFallback(theme.primaryTextTheme),
          )
        : theme;
    return usesDesktopDensity(isWeb: kIsWeb, platform: resolvedPlatform)
        ? _withDesktopDensity(typed)
        : typed;
  }

  static bool usesDesktopDensity({
    required bool isWeb,
    required TargetPlatform platform,
    String? webUserAgent,
  }) {
    return AppPlatformProfile.usesDesktopLayout(
      isWeb: isWeb,
      platform: platform,
      webUserAgent: webUserAgent,
    );
  }

  /// Compact controls and readable desktop typography are separate policies.
  /// Geometry lives in Typography so localization retains it, including CJK.
  static ThemeData _withDesktopDensity(ThemeData theme) {
    // On desktop, VisualDensity.compact subtracts 8dp vertically from button
    // minimumSize and reduces padding. A base minimum height of 40dp cleanly
    // resolves to 32dp under compact density without hard fixedSize clipping.
    final buttonStyle = ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: const WidgetStatePropertyAll(Size(32, 40)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
    final textButtonStyle = ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: const WidgetStatePropertyAll(Size(32, 40)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
    );
    final iconButtonStyle = ButtonStyle(
      visualDensity: VisualDensity.compact,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      minimumSize: const WidgetStatePropertyAll(Size(40, 40)),
      padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
    );

    // ThemeData.localize merges script geometry *under* the base text theme.
    // Writing the desktop roles into the text themes as well as `typography`
    // keeps the compact scale explicit: it survives any script category, and
    // a widget reading `Theme.of(context).textTheme` sees the same sizes
    // before localization runs.
    return theme.copyWith(
      textTheme: _desktopGeometry(theme.textTheme),
      primaryTextTheme: _desktopGeometry(theme.primaryTextTheme),
      visualDensity: VisualDensity.compact,
      filledButtonTheme: FilledButtonThemeData(
        style: theme.filledButtonTheme.style?.merge(buttonStyle) ?? buttonStyle,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            theme.elevatedButtonTheme.style?.merge(buttonStyle) ?? buttonStyle,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            theme.outlinedButtonTheme.style?.merge(buttonStyle) ?? buttonStyle,
      ),
      textButtonTheme: TextButtonThemeData(
        style:
            theme.textButtonTheme.style?.merge(textButtonStyle) ??
            textButtonStyle,
      ),
      iconButtonTheme: IconButtonThemeData(
        style:
            theme.iconButtonTheme.style?.merge(iconButtonStyle) ??
            iconButtonStyle,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style:
            theme.segmentedButtonTheme.style?.merge(buttonStyle) ?? buttonStyle,
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        isDense: true,
        constraints: const BoxConstraints(
          minHeight: AppUiTokens.desktopItemMinHeight,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
      ),
      checkboxTheme: theme.checkboxTheme.copyWith(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashRadius: 14,
      ),
      radioTheme: theme.radioTheme.copyWith(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashRadius: 14,
      ),
      switchTheme: theme.switchTheme.copyWith(
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashRadius: 14,
        padding: EdgeInsets.zero,
      ),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          ),
        ),
      ),
      menuTheme: MenuThemeData(
        style: (theme.menuTheme.style ?? const MenuStyle()).copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(vertical: 4),
          ),
        ),
      ),
      popupMenuTheme: theme.popupMenuTheme.copyWith(
        menuPadding: const EdgeInsets.symmetric(vertical: 4),
      ),
      listTileTheme: theme.listTileTheme.copyWith(
        minTileHeight: AppUiTokens.desktopItemMinHeight,
        minLeadingWidth: 24,
        horizontalTitleGap: 10,
        minVerticalPadding: 4,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      typography: theme.typography.copyWith(
        englishLike: _desktopGeometry(theme.typography.englishLike),
        dense: _desktopGeometry(theme.typography.dense),
        tall: _desktopGeometry(theme.typography.tall),
      ),
    );
  }

  // Applies a compact IDE type ramp to the Material roles: 13dp working text,
  // 12dp supporting text and an 18dp section heading. Material weights, colors
  // and script baselines stay intact. App and system text preferences belong
  // to AppTextScale, not this ramp.
  static TextTheme _desktopGeometry(TextTheme geometry) {
    TextStyle? role(
      TextStyle? style,
      double size,
      double lineHeight, {
      FontWeight weight = FontWeight.w400,
    }) => style?.copyWith(
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: 0,
    );

    // Compact pane headings use Body Large Strong; ordinary labels retain
    // Body/Caption.
    return geometry.copyWith(
      displayLarge: role(
        geometry.displayLarge,
        AppDesktopDensity.heroFontSize,
        AppDesktopDensity.heroLineHeight,
        weight: FontWeight.w600,
      ),
      displayMedium: role(
        geometry.displayMedium,
        AppDesktopDensity.displayFontSize,
        AppDesktopDensity.displayLineHeight,
        weight: FontWeight.w600,
      ),
      displaySmall: role(
        geometry.displaySmall,
        AppDesktopDensity.displayFontSize,
        AppDesktopDensity.displayLineHeight,
        weight: FontWeight.w600,
      ),
      headlineLarge: role(
        geometry.headlineLarge,
        AppDesktopDensity.displayFontSize,
        AppDesktopDensity.displayLineHeight,
        weight: FontWeight.w600,
      ),
      headlineMedium: role(
        geometry.headlineMedium,
        AppDesktopDensity.headingFontSize,
        AppDesktopDensity.headingLineHeight,
        weight: FontWeight.w600,
      ),
      headlineSmall: role(
        geometry.headlineSmall,
        AppDesktopDensity.headingFontSize,
        AppDesktopDensity.headingLineHeight,
        weight: FontWeight.w600,
      ),
      titleLarge: role(
        geometry.titleLarge,
        AppDesktopDensity.titleLargeFontSize,
        AppDesktopDensity.titleLargeLineHeight,
        weight: FontWeight.w600,
      ),
      titleMedium: role(
        geometry.titleMedium,
        AppDesktopDensity.bodyFontSize,
        AppDesktopDensity.bodyLineHeight,
        weight: FontWeight.w600,
      ),
      titleSmall: role(
        geometry.titleSmall,
        AppDesktopDensity.bodyFontSize,
        AppDesktopDensity.bodyLineHeight,
        weight: FontWeight.w600,
      ),
      bodyLarge: role(
        geometry.bodyLarge,
        AppDesktopDensity.bodyLargeFontSize,
        AppDesktopDensity.bodyLargeLineHeight,
      ),
      bodyMedium: role(
        geometry.bodyMedium,
        AppDesktopDensity.bodyFontSize,
        AppDesktopDensity.bodyLineHeight,
      ),
      bodySmall: role(
        geometry.bodySmall,
        AppDesktopDensity.supportingFontSize,
        AppDesktopDensity.supportingLineHeight,
      ),
      labelLarge: role(
        geometry.labelLarge,
        AppDesktopDensity.bodyFontSize,
        AppDesktopDensity.bodyLineHeight,
      ),
      labelMedium: role(
        geometry.labelMedium,
        AppDesktopDensity.supportingFontSize,
        AppDesktopDensity.supportingLineHeight,
      ),
      labelSmall: role(
        geometry.labelSmall,
        AppDesktopDensity.supportingFontSize,
        AppDesktopDensity.supportingLineHeight,
      ),
    );
  }
}
