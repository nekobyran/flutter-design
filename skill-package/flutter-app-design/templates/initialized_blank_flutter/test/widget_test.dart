import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:initialized_blank_flutter/src/app.dart';
import 'package:initialized_blank_flutter/src/shared/widgets/app_toast.dart';
import 'package:initialized_blank_flutter/src/shared/windows_app_shell.dart';

void main() {
  testWidgets('blank Material 3 app starts cleanly', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('Ready'), findsOneWidget);
    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.debugShowCheckedModeBanner, isFalse);
    expect(materialApp.theme?.useMaterial3, isTrue);
  });

  testWidgets('root keeps one shared toast scope above the window shell', (
    tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    final scope = find.byType(AppToastScope);
    final shell = find.byType(AppWindowsShell);
    final host = find.byType(AppToastHost);

    expect(scope, findsOneWidget);
    expect(shell, findsOneWidget);
    expect(host, findsOneWidget);
    expect(
      find.descendant(of: shell, matching: host),
      findsOneWidget,
      reason: 'the toast host stays inside the shell to inherit the caption',
    );
    expect(
      find.ancestor(of: shell, matching: scope),
      findsOneWidget,
      reason: 'the scope stays above the shell so every route shares it',
    );
    expect(
      identical(
        tester.widget<AppToastScope>(scope).controller,
        tester.widget<AppToastHost>(host).controller,
      ),
      isTrue,
    );
  });
}
