import 'dart:io';

String? resolveFastStartFlutterExecutable() {
  final separator = Platform.isWindows ? ';' : ':';
  final pathEntries =
      Platform.environment['PATH']?.split(separator) ?? const <String>[];
  final names = Platform.isWindows
      ? const <String>['flutter.bat', 'flutter.exe']
      : const <String>['flutter'];

  for (final directory in pathEntries) {
    if (directory.trim().isEmpty) {
      continue;
    }
    for (final name in names) {
      final candidate = File(_join(directory, name));
      if (candidate.existsSync()) {
        return candidate.absolute.path;
      }
    }
  }

  for (final root in <String?>[
    Platform.environment['FLUTTER_ROOT'],
    if (Platform.isWindows) r'D:\vibecoding\sdk\flutter',
    if (Platform.isWindows) r'H:\vibecoding\sdk\flutter',
  ]) {
    if (root == null || root.trim().isEmpty) {
      continue;
    }
    final candidate = File(
      _join(root, 'bin', Platform.isWindows ? 'flutter.bat' : 'flutter'),
    );
    if (candidate.existsSync()) {
      return candidate.absolute.path;
    }
  }

  return null;
}

Future<List<Map<String, Object?>>> benchmarkFastStartWebBuilds({
  required Directory root,
  required String? flutterExecutable,
  required int timeoutSeconds,
}) async {
  if (flutterExecutable == null) {
    throw StateError(
      'Flutter executable was not found; benchmark requires Flutter on PATH '
      'or under D:/vibecoding/sdk/flutter or H:/vibecoding/sdk/flutter.',
    );
  }

  final help = await Process.run(
    flutterExecutable,
    const <String>['build', 'web', '--help'],
    workingDirectory: root.path,
    runInShell: Platform.isWindows,
  );
  if (help.exitCode != 0) {
    throw StateError('Could not inspect flutter build web capabilities.');
  }

  final helpText = '${help.stdout}\n${help.stderr}';
  final common = <String>['build', 'web', '--release'];
  if (helpText.contains('--no-web-resources-cdn')) {
    common.add('--no-web-resources-cdn');
  }

  final variants = <({String name, List<String> arguments})>[
    (name: 'dart2js', arguments: <String>[...common]),
  ];
  if (RegExp(r'^\s*--wasm\s', multiLine: true).hasMatch(helpText)) {
    variants.add((name: 'wasm', arguments: <String>[...common, '--wasm']));
    if (helpText.contains('--enable-wasm-deferred-loading')) {
      variants.add((
        name: 'wasm-deferred',
        arguments: <String>[
          ...common,
          '--wasm',
          '--enable-wasm-deferred-loading',
        ],
      ));
    }
  }

  final totalWatch = Stopwatch()..start();
  final results = <Map<String, Object?>>[];

  for (final variant in variants) {
    if (totalWatch.elapsed.inSeconds >= timeoutSeconds) {
      results.add(<String, Object?>{
        'variant': variant.name,
        'ok': false,
        'skipped': true,
        'durationMs': 0,
        'totalBytes': 0,
        'startupBytes': 0,
        'startupFiles': <Object?>[],
        'engineCandidateBytes': 0,
        'engineCandidateFiles': <Object?>[],
        'message': 'benchmark timeout budget exhausted before this variant',
      });
      continue;
    }

    final watch = Stopwatch()..start();
    final process = await Process.run(
      flutterExecutable,
      variant.arguments,
      workingDirectory: root.path,
      runInShell: Platform.isWindows,
    );
    watch.stop();

    final payload = process.exitCode == 0
        ? _buildPayload(root)
        : <String, Object?>{
            'totalBytes': 0,
            'startupBytes': 0,
            'startupFiles': <Object?>[],
            'engineCandidateBytes': 0,
            'engineCandidateFiles': <Object?>[],
          };

    final failureText = ('${process.stdout}\n${process.stderr}').trim();
    results.add(<String, Object?>{
      'variant': variant.name,
      'ok': process.exitCode == 0,
      'skipped': false,
      'durationMs': watch.elapsedMilliseconds,
      ...payload,
      'message': process.exitCode == 0
          ? 'build completed'
          : failureText.split('\n').first,
    });
  }

  totalWatch.stop();
  return results;
}

Map<String, Object?> _buildPayload(Directory root) {
  final buildRoot = Directory(_join(root.path, 'build', 'web'));
  if (!buildRoot.existsSync()) {
    return <String, Object?>{
      'totalBytes': 0,
      'startupBytes': 0,
      'startupFiles': <Object?>[],
      'engineCandidateBytes': 0,
      'engineCandidateFiles': <Object?>[],
    };
  }

  final files = buildRoot.listSync(recursive: true).whereType<File>().toList();
  final startup = <Map<String, Object?>>[];
  final engine = <Map<String, Object?>>[];
  var totalBytes = 0;
  var startupBytes = 0;
  var engineBytes = 0;

  for (final file in files) {
    final length = file.lengthSync();
    totalBytes += length;
    final relative = _relativePath(
      buildRoot.path,
      file.path,
    ).replaceAll(r'\', '/');

    if (RegExp(
      r'^(flutter_bootstrap\.js|flutter\.js|main\.dart\.(js|mjs|wasm))$',
    ).hasMatch(relative)) {
      startupBytes += length;
      startup.add(<String, Object?>{'path': relative, 'bytes': length});
    }

    if (RegExp(r'^canvaskit/.+\.(js|wasm)$').hasMatch(relative) &&
        !relative.endsWith('.symbols')) {
      engineBytes += length;
      engine.add(<String, Object?>{'path': relative, 'bytes': length});
    }
  }

  return <String, Object?>{
    'totalBytes': totalBytes,
    'startupBytes': startupBytes,
    'startupFiles': startup,
    'engineCandidateBytes': engineBytes,
    'engineCandidateFiles': engine,
  };
}

String _relativePath(String from, String to) {
  final fromPath = Directory(from).absolute.path;
  final toPath = File(to).absolute.path;
  if (toPath.startsWith(fromPath)) {
    return toPath
        .substring(fromPath.length)
        .replaceFirst(RegExp(r'^[\\/]+'), '');
  }
  return toPath;
}

String _join(String first, String second, [String? third, String? fourth]) {
  final parts = <String>[first, second, ?third, ?fourth];
  var current = parts.first;
  for (final part in parts.skip(1)) {
    current = current.endsWith(Platform.pathSeparator)
        ? current + part
        : current + Platform.pathSeparator + part;
  }
  return current;
}
