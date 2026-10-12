import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/flutter_design.dart';

void main() {
  testWidgets('public Windows shell APIs compile through the package barrel', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      final navigatorKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: AppWindowsShell(
            navigatorKey: navigatorKey,
            title: 'Package shell',
            closeTopTransientLayer: () => false,
            child: WindowsBackdropMaterial(
              wallpaperPath: null,
              child: const Directionality(
                textDirection: TextDirection.ltr,
                child: Text('package-shell-content'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('package-shell-content'), findsOneWidget);
      expect(find.byType(AppWindowsShell), findsOneWidget);
      expect(find.byType(WindowChrome), findsOneWidget);
      expect(find.byType(WindowsBackdropMaterial), findsOneWidget);

      bool handleEscape() => false;
      final AppEscapeHandler handler = handleEscape;
      expect(handler(), isFalse);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
