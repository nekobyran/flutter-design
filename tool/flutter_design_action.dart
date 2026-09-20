import 'dart:convert';
import 'dart:io';

import 'flutter_design_domain.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/flutter_design_action.dart <action>',
    );
    exitCode = 64;
    return;
  }

  try {
    final action = parseFlutterDesignAction(args.single);
    final result = await FlutterDesignDomain().run(action);
    if (result.stdout.isNotEmpty) stderr.write(result.stdout);
    if (result.stderr.isNotEmpty) stderr.write(result.stderr);
    stdout.writeln(jsonEncode(result.toJson()));
    exitCode = result.exitCode;
  } on Object catch (error, stackTrace) {
    stdout.writeln(jsonEncode(<String, Object?>{
      'action': args.single,
      'status': 'FAIL',
      'exitCode': 70,
      'error': error.toString(),
    }));
    stderr.writeln(stackTrace);
    exitCode = 70;
  }
}
