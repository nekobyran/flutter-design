import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_design/flutter_design.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _WireNode = ({List<int> children, bool slider, String value});

// Record the actual incremental packets, not just the final Dart tree. Windows
// AXTree rejects a packet if a serialized node cannot be reached from the root.
class _WireBinding extends AutomatedTestWidgetsFlutterBinding {
  final nodes = <int, _WireNode>{};
  final rejectedPackets = <Set<int>>[];

  @override
  ui.SemanticsUpdateBuilder createSemanticsUpdateBuilder() =>
      _WireBuilder(this);
}

class _WireBuilder implements ui.SemanticsUpdateBuilder {
  _WireBuilder(this.binding);

  final _WireBinding binding;
  final _delegate = ui.SemanticsUpdateBuilder();
  final _updated = <int>{};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #updateNode) {
      final args = invocation.namedArguments;
      final id = args[#id] as int;
      binding.nodes[id] = (
        children: List<int>.from(args[#childrenInTraversalOrder] as List<int>),
        slider: (args[#flags] as ui.SemanticsFlags).isSlider,
        value: args[#value] as String,
      );
      _updated.add(id);
      return Function.apply(
        _delegate.updateNode,
        invocation.positionalArguments,
        invocation.namedArguments,
      );
    }
    if (invocation.memberName == #updateCustomAction) {
      return Function.apply(
        _delegate.updateCustomAction,
        invocation.positionalArguments,
        invocation.namedArguments,
      );
    }
    return super.noSuchMethod(invocation);
  }

  @override
  ui.SemanticsUpdate build() {
    final reachable = <int>{};
    void visit(int id) {
      if (!reachable.add(id)) return;
      for (final child in binding.nodes[id]?.children ?? const <int>[]) {
        visit(child);
      }
    }

    visit(0);
    final orphanIds = _updated.difference(reachable);
    if (orphanIds.isNotEmpty) binding.rejectedPackets.add(orphanIds);
    return _delegate.build();
  }
}

void main() {
  final binding = _WireBinding();

  for (final modal in [false, true]) {
    testWidgets(
      'official slider keeps keyboard, indicator and reachable semantics '
      'in ${modal ? 'a dialog' : 'a pushed page'}',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        final semantics = tester.ensureSemantics();
        final focus = FocusNode();
        addTearDown(focus.dispose);
        try {
          binding.nodes.clear();
          binding.rejectedPackets.clear();
          final key = GlobalKey<NavigatorState>();
          var value = .3;
          await tester.pumpWidget(
            MaterialApp(
              navigatorKey: key,
              home: const Scaffold(body: Text('home')),
            ),
          );
          await tester.pumpAndSettle();

          Widget slider(BuildContext context) => StatefulBuilder(
            builder: (context, setState) => AppSliderOverlay(
              child: Slider(
                focusNode: focus,
                value: value,
                divisions: 10,
                label: '${(value * 100).round()}',
                semanticFormatterCallback: (value) =>
                    '${(value * 100).round()}%',
                onChanged: (next) => setState(() => value = next),
              ),
            ),
          );

          if (modal) {
            showAppMaterialDialog<void>(
              key.currentContext!,
              builder: (context) =>
                  Material(child: SizedBox(width: 400, child: slider(context))),
            );
          } else {
            key.currentState!.push<void>(
              MaterialPageRoute(
                builder: (context) => Scaffold(body: slider(context)),
              ),
            );
          }
          await tester.pumpAndSettle();
          expect(binding.rejectedPackets, isEmpty);
          expect(binding.nodes.values.any((node) => node.slider), isTrue);
          expect(
            binding.nodes.values.any((node) => node.value == '30%'),
            isTrue,
          );

          focus.requestFocus();
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
          await tester.pumpAndSettle();
          expect(value, closeTo(.4, .001));

          final gesture = await tester.startGesture(
            tester.getCenter(find.byType(Slider)),
          );
          await tester.pump(const Duration(milliseconds: 300));
          await gesture.moveBy(const Offset(80, 0));
          await tester.pump(const Duration(milliseconds: 300));
          expect(binding.rejectedPackets, isEmpty);
          await gesture.up();
          await tester.pumpAndSettle();
          expect(value, greaterThan(.4));
          key.currentState!.pop();
          await tester.pumpAndSettle();
          expect(find.text('home'), findsOneWidget);
          expect(binding.rejectedPackets, isEmpty);
        } finally {
          semantics.dispose();
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }
}
