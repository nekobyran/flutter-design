import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_design/flutter_design.dart';

Future<Uint8List> _captureFrame(WidgetTester tester, GlobalKey key) async {
  final bytes = await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

bool _framesDiffer(Uint8List first, Uint8List second) {
  if (first.length != second.length) return true;
  for (var index = 0; index < first.length; index++) {
    if (first[index] != second[index]) return true;
  }
  return false;
}

void main() {
  testWidgets('shows only the progress arc without a background indicator', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppCircularCapacityIndicator(
            progress: .42,
            title: '存储空间',
            semanticsLabel: '存储空间容量',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('存储空间'), findsOneWidget);
    final indicator = tester.widget<AppCircularCapacityIndicator>(
      find.byType(AppCircularCapacityIndicator),
    );
    expect(indicator.semanticsLabel, '存储空间容量');
    final wave = tester.widget<AppWavyProgressIndicator>(
      find.byType(AppWavyProgressIndicator),
    );
    expect(wave.shape, AppWavyProgressShape.circular);
    expect(wave.trackColor, Colors.transparent);
    expect(wave.value, closeTo(.42, .001));
    expect(tester.hasRunningAnimations, isTrue);

    final center = tester.widget<Container>(
      find
          .ancestor(
            of: find.byKey(const ValueKey('capacity-indicator-percentage')),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = center.decoration! as BoxDecoration;
    expect(decoration.color, Colors.transparent);
  });

  testWidgets('animates percentage changes smoothly', (tester) async {
    var progress = .2;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return AppCircularCapacityIndicator(
                progress: progress,
                duration: const Duration(milliseconds: 400),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('20%'), findsOneWidget);

    update(() => progress = .8);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final animatedText = tester.widget<Text>(
      find.byKey(const ValueKey('capacity-indicator-percentage')),
    );
    final animatedPercent = int.parse(animatedText.data!.replaceAll('%', ''));
    expect(animatedPercent, greaterThan(20));
    expect(animatedPercent, lessThan(80));

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('80%'), findsOneWidget);
  });

  testWidgets('reduced motion jumps directly to the new percentage', (
    tester,
  ) async {
    var progress = .15;
    late StateSetter update;
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return RepaintBoundary(
                  key: key,
                  child: AppCircularCapacityIndicator(progress: progress),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('15%'), findsOneWidget);

    update(() => progress = .72);
    await tester.pump();

    expect(find.text('72%'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
    final firstFrame = await _captureFrame(tester, key);

    await tester.pump(const Duration(milliseconds: 250));

    final secondFrame = await _captureFrame(tester, key);
    expect(_framesDiffer(firstFrame, secondFrame), isFalse);
  });

  testWidgets('determinate capacity wave paints changing frames', (
    tester,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: const AppCircularCapacityIndicator(progress: .42),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.hasRunningAnimations, isTrue);
    final firstFrame = await _captureFrame(tester, key);

    await tester.pump(const Duration(milliseconds: 250));

    expect(tester.hasRunningAnimations, isTrue);
    final secondFrame = await _captureFrame(tester, key);
    expect(_framesDiffer(firstFrame, secondFrame), isTrue);
  });
}
