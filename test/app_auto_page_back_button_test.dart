import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

const _pageBackKey = ValueKey('app-page-header-auto-back');

Widget _rootPage() {
  return MaterialApp(
    home: Builder(
      builder: (context) => Column(
        children: [
          const AppPageHeader(title: 'Root'),
          TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const Scaffold(body: AppPageHeader(title: 'Nested')),
              ),
            ),
            child: const Text('Open'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('root page keeps its leading area empty', (tester) async {
    await tester.pumpWidget(_rootPage());
    await tester.pumpAndSettle();

    expect(find.byKey(_pageBackKey), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('pushed page shows back and pops on press', (tester) async {
    await tester.pumpWidget(_rootPage());
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byKey(_pageBackKey), findsOneWidget);

    await tester.tap(find.byKey(_pageBackKey));
    await tester.pumpAndSettle();

    expect(find.text('Nested'), findsNothing);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('route that handles the pop internally shows back', (
    tester,
  ) async {
    await tester.pumpWidget(_rootPage());
    await tester.pumpAndSettle();
    expect(find.byKey(_pageBackKey), findsNothing);

    final route = ModalRoute.of(tester.element(find.byType(AppPageHeader)))!;
    route.addLocalHistoryEntry(LocalHistoryEntry());
    await tester.pump();
    expect(find.byKey(_pageBackKey), findsOneWidget);

    await tester.tap(find.byKey(_pageBackKey));
    await tester.pump();

    expect(route.willHandlePopInternally, isFalse);
    expect(find.text('Root'), findsOneWidget);
  });

  testWidgets('explicit leading replaces the automatic button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: AppPageHeader(
                    title: 'Nested',
                    leading: IconButton(
                      key: const ValueKey('custom-leading'),
                      tooltip: '自定义',
                      onPressed: () {},
                      icon: const Icon(Icons.menu_rounded),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('custom-leading')), findsOneWidget);
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
    expect(find.byKey(_pageBackKey), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('automaticallyImplyLeading false suppresses the button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(
                      body: AppPageHeader(
                        title: 'Nested',
                        automaticallyImplyLeading: false,
                      ),
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.byKey(_pageBackKey), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('explicit button runs its callback instead of popping', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: AppAutoPageBackButton(
                        key: const ValueKey('custom-back'),
                        onPressed: () => pressed = true,
                      ),
                    ),
                  ),
                ),
                child: const Text('Open'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('custom-back')));
    await tester.pumpAndSettle();

    expect(pressed, isTrue);
    expect(find.byKey(const ValueKey('custom-back')), findsOneWidget);
  });

  testWidgets('explicit button stays hidden on a root route', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppAutoPageBackButton())),
    );

    expect(find.byType(IconButton), findsNothing);
  });
}
