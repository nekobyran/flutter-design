import 'dart:io';

Future<String> createOpenWithShowcaseFile() async {
  final file = File(
    '${Directory.systemTemp.path}${Platform.pathSeparator}flutter_design_open_with_demo.txt',
  );
  await file.writeAsString('Flutter Design 自绘“更多方式打开”测试文件。\n');
  return file.path;
}
