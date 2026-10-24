import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'src/flutter_design_updater.dart';

Future<void> main(List<String> arguments) async {
  stdout.encoding = utf8;
  stderr.encoding = utf8;

  var projectRoot = Directory.current.path;
  String? packageRoot;
  String? skillRoot;
  String? flutterExecutable;
  String? dartExecutable;
  String? pwshExecutable;
  var dryRun = false;
  var syncTemplate = true;
  var runPubGet = true;

  for (var index = 0; index < arguments.length; index++) {
    switch (arguments[index]) {
      case '--project-root':
        if (++index == arguments.length) {
          _usage('--project-root requires a path.');
        }
        projectRoot = arguments[index];
      case '--package-root':
        if (++index == arguments.length) {
          _usage('--package-root requires a path.');
        }
        packageRoot = arguments[index];
      case '--skill-root':
        if (++index == arguments.length) {
          _usage('--skill-root requires a path.');
        }
        skillRoot = arguments[index];
      case '--flutter':
        if (++index == arguments.length) {
          _usage('--flutter requires an executable path.');
        }
        flutterExecutable = arguments[index];
      case '--dart':
        if (++index == arguments.length) {
          _usage('--dart requires an executable path.');
        }
        dartExecutable = arguments[index];
      case '--pwsh':
        if (++index == arguments.length) {
          _usage('--pwsh requires an executable path.');
        }
        pwshExecutable = arguments[index];
      case '--dry-run':
        dryRun = true;
      case '--skip-template':
        syncTemplate = false;
      case '--skip-pub-get':
        runPubGet = false;
      default:
        _usage('Unknown argument: ${arguments[index]}');
    }
  }

  try {
    final resolvedPackageRoot =
        packageRoot ??
        File.fromUri(
          (await Isolate.resolvePackageUri(
            Uri.parse('package:flutter_design/flutter_design.dart'),
          ))!,
        ).parent.parent.path;
    final result = await FlutterDesignUpdater(
      projectRoot: projectRoot,
      packageRoot: resolvedPackageRoot,
      skillRoot: skillRoot,
      flutterExecutable: flutterExecutable,
      dartExecutable: dartExecutable,
      pwshExecutable: pwshExecutable,
    ).run(dryRun: dryRun, syncTemplate: syncTemplate, runPubGet: runPubGet);
    stdout.writeln(jsonEncode(result.toJson()));
  } on Object catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}

Never _usage(String message) {
  stderr.writeln(message);
  exitCode = 64;
  exit(64);
}
