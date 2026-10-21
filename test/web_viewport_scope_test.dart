import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/web_viewport_scope.dart';

void main() {
  testWidgets('keyboard avoidance restores the layout and keeps editor state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final observed = ValueNotifier<double>(0);
    final controller = TextEditingController();
    addTearDown(observed.dispose);
    addTearDown(controller.dispose);
    String? submitted;
    const bodyKey = ValueKey('keyboard-body');
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) =>
            WebViewportScope(bottomInset: observed, child: child!),
        home: Scaffold(
          body: ColoredBox(
            key: bodyKey,
            color: Colors.white,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: TextField(
                controller: controller,
                onSubmitted: (text) => submitted = text,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'retained input');
    final editor = tester.state<EditableTextState>(find.byType(EditableText));
    final fullBottom = tester.getBottomRight(find.byKey(bodyKey)).dy;
    expect(fullBottom, 800);

    observed.value = 300;
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(find.byKey(bodyKey)).dy, 500);
    expect(
      tester.getBottomRight(find.byType(TextField)).dy,
      lessThanOrEqualTo(500),
    );
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editor),
    );
    expect(editor.widget.focusNode.hasFocus, isTrue);
    expect(controller.text, 'retained input');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(submitted, 'retained input');

    observed.value = 0;
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(find.byKey(bodyKey)).dy, fullBottom);
    expect(
      tester.state<EditableTextState>(find.byType(EditableText)),
      same(editor),
    );
    expect(controller.text, 'retained input');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'observed keyboard merges with engine insets and preserves safe areas',
    (tester) async {
      final observed = ValueNotifier<double>(0);
      addTearDown(observed.dispose);
      final original = MediaQueryData(
        size: const Size(400, 800),
        viewInsets: const EdgeInsets.fromLTRB(1, 2, 3, 200),
        padding: const EdgeInsets.fromLTRB(3, 4, 5, 40),
        viewPadding: const EdgeInsets.fromLTRB(4, 6, 8, 240),
        textScaler: TextScaler.linear(1.25),
        accessibleNavigation: true,
        disableAnimations: true,
      );
      late MediaQueryData actual;
      await tester.pumpWidget(
        MediaQuery(
          data: original,
          child: WebViewportScope(
            bottomInset: observed,
            child: Builder(
              builder: (context) {
                actual = MediaQuery.of(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(actual, original);
      observed.value = 100;
      await tester.pump();
      expect(actual, original);
      observed.value = 220;
      await tester.pump();
      expect(
        actual,
        original.copyWith(
          viewInsets: const EdgeInsets.fromLTRB(1, 2, 3, 220),
          padding: const EdgeInsets.fromLTRB(3, 4, 5, 20),
        ),
      );
      observed.value = 300;
      await tester.pump();
      expect(
        actual,
        original.copyWith(
          viewInsets: const EdgeInsets.fromLTRB(1, 2, 3, 300),
          padding: const EdgeInsets.fromLTRB(3, 4, 5, 0),
        ),
      );
      observed.value = 0;
      await tester.pump();
      expect(actual, original);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
