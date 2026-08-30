import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_design/src/shared/platform/app_file_picker_platform.dart';
import 'package:flutter_design/src/shared/widgets/app_file_picker.dart';

final class _FakeFilePickerPlatform implements AppFilePickerPlatform {
  int callCount = 0;
  List<XTypeGroup> lastTypeGroups = const <XTypeGroup>[];

  @override
  Future<XFile?> pickFile(List<XTypeGroup> acceptedTypeGroups) async {
    callCount += 1;
    lastTypeGroups = acceptedTypeGroups;
    return XFile('C:/fake/example.txt');
  }
}

void main() {
  testWidgets(
    'file picker delegates to the platform adapter and keeps value controlled',
    (tester) async {
      final platform = _FakeFilePickerPlatform();
      XFile? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Center(
                child: SizedBox(
                  width: 420,
                  child: AppFilePickerButton(
                    platform: platform,
                    value: selected,
                    onChanged: (file) => setState(() => selected = file),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('未选择文件'), findsOneWidget);
      await tester.tap(find.text('选择文件'));
      await tester.pumpAndSettle();

      expect(platform.callCount, 1);
      expect(platform.lastTypeGroups, isEmpty);
      expect(selected?.path, 'C:/fake/example.txt');
      expect(selected, isNotNull);
      expect(find.text(selected!.name), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
