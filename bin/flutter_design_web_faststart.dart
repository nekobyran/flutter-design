import 'dart:convert';
import 'dart:io';

// `web_faststart.dart` is a barrel that also exports the Flutter-dependent
// runtime helper, so importing it would pull `dart:ui` into this pure Dart
// CLI. Import the tooling library directly so
// `dart run flutter_design:flutter_design_web_faststart` works without Flutter.
import 'package:flutter_design/src/tooling/flutter_web_faststart_optimizer.dart';

Future<void> main(List<String> arguments) async {
  try {
    final parsed = _Arguments.parse(arguments);
    final report = await FlutterWebFastStartOptimizer().optimize(
      FlutterWebFastStartOptions(
        projectRoot: parsed.projectRoot,
        criticalAssets: parsed.criticalAssets,
        benchmark: parsed.benchmark,
        dryRun: parsed.dryRun,
        timeoutSeconds: parsed.timeoutSeconds,
      ),
    );

    if (parsed.output == 'json') {
      stdout.writeln(jsonEncode(report));
      return;
    }

    stdout.writeln('Flutter Web FastStart: ${report['projectRoot']}');
    stdout.writeln(
      'Applied: ${report['applied']}; changed: ${(report['changedFiles'] as List<Object?>).join(', ')}',
    );
    stdout.writeln(
      'Critical assets: ${(report['criticalAssets'] as List<Object?>).length}',
    );

    final mainStartup = report['mainStartup'] as Map<String, Object?>;
    final awaits = mainStartup['blockingAwaits'] as List<Object?>;
    stdout.writeln('Pre-runApp awaits: ${awaits.length}');
    for (final item in awaits.cast<Map<String, Object?>>()) {
      stdout.writeln('  line ${item['line']}: ${item['code']}');
    }

    for (final item
        in (report['benchmark'] as List<Object?>)
            .cast<Map<String, Object?>>()) {
      stdout.writeln(
        'Benchmark ${item['variant']}: ok=${item['ok']} durationMs=${item['durationMs']} startupBytes=${item['startupBytes']} engineCandidateBytes=${item['engineCandidateBytes']} totalBytes=${item['totalBytes']}',
      );
    }
  } catch (error) {
    final message = _cleanError(error);
    if (_wantsJson(arguments)) {
      stdout.writeln(
        jsonEncode(<String, Object?>{
          'schemaVersion': 2,
          'ok': false,
          'error': message,
        }),
      );
    } else {
      stderr.writeln('Flutter Web FastStart failed: $message');
    }
    exitCode = 1;
  }
}

bool _wantsJson(List<String> arguments) {
  for (var index = 0; index < arguments.length - 1; index++) {
    if (arguments[index] == '--output' &&
        arguments[index + 1].toLowerCase() == 'json') {
      return true;
    }
  }
  return false;
}

String _cleanError(Object error) {
  final text = error.toString();
  return text
      .replaceFirst('Bad state: ', '')
      .replaceFirst('FormatException: ', '');
}

class _Arguments {
  const _Arguments({
    required this.projectRoot,
    required this.criticalAssets,
    required this.benchmark,
    required this.dryRun,
    required this.output,
    required this.timeoutSeconds,
  });

  final String projectRoot;
  final List<String> criticalAssets;
  final bool benchmark;
  final bool dryRun;
  final String output;
  final int timeoutSeconds;

  static _Arguments parse(List<String> arguments) {
    String? projectRoot;
    final criticalAssets = <String>[];
    var benchmark = false;
    var dryRun = false;
    var output = 'text';
    var timeoutSeconds = 1800;

    for (var index = 0; index < arguments.length; index++) {
      final argument = arguments[index];
      switch (argument) {
        case '--project-root':
          projectRoot = _value(arguments, ++index, argument);
        case '--critical-asset':
          criticalAssets.add(_value(arguments, ++index, argument));
        case '--critical-asset-json':
          final decoded = jsonDecode(_value(arguments, ++index, argument));
          if (decoded is! List) {
            throw const FormatException(
              '--critical-asset-json must be a JSON array.',
            );
          }
          criticalAssets.addAll(decoded.map((value) => value.toString()));
        case '--benchmark':
          benchmark = true;
        case '--dry-run':
          dryRun = true;
        case '--output':
          output = _value(arguments, ++index, argument).toLowerCase();
          if (output != 'text' && output != 'json') {
            throw const FormatException('--output must be text or json.');
          }
        case '--timeout-seconds':
          timeoutSeconds = int.parse(_value(arguments, ++index, argument));
          if (timeoutSeconds < 60 || timeoutSeconds > 86400) {
            throw const FormatException(
              '--timeout-seconds must be from 60 to 86400.',
            );
          }
        case '--help':
        case '-h':
          stdout.writeln(
            'dart run flutter_design:flutter_design_web_faststart '
            '--project-root <flutter-project> '
            '[--critical-asset <path>] [--benchmark] [--dry-run] '
            '[--output text|json] [--timeout-seconds <seconds>]',
          );
          exit(0);
        default:
          throw FormatException('Unknown argument: $argument');
      }
    }

    if (projectRoot == null || projectRoot.trim().isEmpty) {
      throw const FormatException('--project-root is required.');
    }

    return _Arguments(
      projectRoot: projectRoot,
      criticalAssets: criticalAssets,
      benchmark: benchmark,
      dryRun: dryRun,
      output: output,
      timeoutSeconds: timeoutSeconds,
    );
  }

  static String _value(List<String> arguments, int index, String name) {
    if (index >= arguments.length) {
      throw FormatException('$name requires a value.');
    }
    return arguments[index];
  }
}
