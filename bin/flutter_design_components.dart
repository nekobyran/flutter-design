import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../tool/flutter_design_component_query.dart';

Future<void> main(List<String> arguments) async {
  stdout.encoding = utf8;
  stderr.encoding = utf8;
  String? projectRoot;
  final names = <String>[];
  for (var index = 0; index < arguments.length; index++) {
    final argument = arguments[index];
    if (argument == '--project-root') {
      if (index + 1 == arguments.length) {
        stderr.writeln('--project-root requires a path.');
        exitCode = 64;
        return;
      }
      projectRoot = arguments[++index];
    } else {
      names.add(argument);
    }
  }
  try {
    final resolvedRoot =
        projectRoot ??
        File.fromUri(
          (await Isolate.resolvePackageUri(
            Uri.parse('package:flutter_design/flutter_design.dart'),
          ))!,
        ).parent.parent.path;
    stdout.writeln(
      jsonEncode(
        await FlutterDesignComponentQuery(resolvedRoot).query(names: names),
      ),
    );
  } on ArgumentError catch (error) {
    stderr.writeln(error.message);
    exitCode = 64;
  }
}
