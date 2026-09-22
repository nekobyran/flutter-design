import 'dart:async';
import 'dart:convert';
import 'dart:io';

enum FlutterDesignAction {
  resolveWorkspace,
  formatCheck,
  analyzeUi,
  testUi,
  analyzeWorkspace,
  testWorkspace,
  resolveConsumerSmoke,
  analyzeConsumerSmoke,
  testConsumerSmoke,
  analyzeRoot,
  testRoot,
  resolveTemplate,
  analyzeTemplate,
  testTemplate,
  syncTemplateArchive,
  verifyTemplateArchive,
  verifyKotlinSkill,
  buildAndroidRelease,
  buildAndroidReleaseSlim,
  buildWindowsRelease,
  buildBlankWindowsRelease,
}

final class FlutterDesignActionResult {
  const FlutterDesignActionResult({
    required this.action,
    required this.command,
    required this.workingDirectory,
    required this.exitCode,
    required this.stdout,
    required this.stderr,
    required this.artifacts,
  });

  final FlutterDesignAction action;
  final List<String> command;
  final String workingDirectory;
  final int exitCode;
  final String stdout;
  final String stderr;
  final List<String> artifacts;

  bool get passed => exitCode == 0;

  Map<String, Object?> toJson() => <String, Object?>{
        'action': action.name,
        'command': command,
        'workingDirectory': workingDirectory,
        'status': passed ? 'PASS' : 'FAIL',
        'exitCode': exitCode,
        'stdout': stdout,
        'stderr': stderr,
        'artifacts': artifacts,
      };
}

final class FlutterDesignDomain {
  FlutterDesignDomain({String? projectRoot})
      : projectRoot = projectRoot ?? _defaultProjectRoot();

  final String projectRoot;

  String get templateRoot => _join(
        projectRoot,
        'skill-package/flutter-app-design/templates/initialized_blank_flutter',
      );

  String get consumerSmokeRoot => _join(
        projectRoot,
        'tool/package_consumer_smoke',
      );

  Future<FlutterDesignActionResult> run(FlutterDesignAction action) async {
    if (action == FlutterDesignAction.testRoot) {
      return _runRootTestsWithRecovery();
    }
    return _runSpec(action, _spec(action));
  }

  Future<FlutterDesignActionResult> _runSpec(
    FlutterDesignAction action,
    _ActionSpec spec, {
    Duration? timeout,
  }) async {
    final result = await _runProcess(spec, timeout: timeout);
    return FlutterDesignActionResult(
      action: action,
      command: spec.command,
      workingDirectory: spec.workingDirectory,
      exitCode: result.exitCode,
      stdout: result.stdout,
      stderr: result.stderr,
      artifacts: _artifactsFor(action, spec.workingDirectory),
    );
  }

  Future<FlutterDesignActionResult> _runRootTestsWithRecovery() async {
    const budget = Duration(minutes: 20);
    final deadline = DateTime.now().add(budget);
    final aggregateSpec = _spec(FlutterDesignAction.testRoot);
    final aggregate = await _runProcess(
      aggregateSpec,
      timeout: _remaining(deadline),
    );
    if (aggregate.exitCode == 0 || !_isFlutterTestHostFailure(aggregate)) {
      return FlutterDesignActionResult(
        action: FlutterDesignAction.testRoot,
        command: aggregateSpec.command,
        workingDirectory: aggregateSpec.workingDirectory,
        exitCode: aggregate.exitCode,
        stdout: aggregate.stdout,
        stderr: aggregate.stderr,
        artifacts: const <String>[],
      );
    }

    final combined = '${aggregate.stdout}\n${aggregate.stderr}';
    final paths = _failedRootTestPaths(combined);
    final recoveryPaths = paths.isEmpty ? _topLevelRootTests() : paths;
    final limitedPaths = recoveryPaths.take(64).toList(growable: false);
    final out = StringBuffer()
      ..writeln(
        'Aggregate Flutter test host failed; retrying '
        '${limitedPaths.length} affected test file(s) in isolation.',
      )
      ..write(aggregate.stdout);
    final err = StringBuffer()..write(aggregate.stderr);
    var exitCode = aggregate.exitCode;

    for (final relative in limitedPaths) {
      out
        ..writeln()
        ..writeln('TestFile: $relative');
      final isolated = await _runProcess(
        _root(<String>[
          'flutter',
          'test',
          '--no-pub',
          '--concurrency=1',
          relative,
        ]),
        timeout: _remaining(deadline),
      );
      out.write(isolated.stdout);
      err.write(isolated.stderr);
      exitCode = isolated.exitCode;
      if (exitCode != 0) break;
    }

    return FlutterDesignActionResult(
      action: FlutterDesignAction.testRoot,
      command: aggregateSpec.command,
      workingDirectory: aggregateSpec.workingDirectory,
      exitCode: exitCode,
      stdout: out.toString(),
      stderr: err.toString(),
      artifacts: const <String>[],
    );
  }

  bool _isFlutterTestHostFailure(_CapturedProcess result) {
    final output = '${result.stdout}\n${result.stderr}';
    return result.exitCode == 79 ||
        output.contains('did not complete') ||
        output.contains('Connection closed before test suite loaded');
  }

  List<String> _failedRootTestPaths(String output) {
    final paths = <String>[];
    final seen = <String>{};
    final pattern = RegExp(r'(test[\\/][^:\r\n"]+?\.dart)', caseSensitive: false);
    for (final match in pattern.allMatches(output)) {
      final relative = match.group(1)!.replaceAll('\\', '/');
      if (!seen.add(relative)) continue;
      if (File(_join(projectRoot, relative)).existsSync()) paths.add(relative);
    }
    return paths;
  }

  List<String> _topLevelRootTests() {
    final directory = Directory(_join(projectRoot, 'test'));
    if (!directory.existsSync()) return const <String>[];
    final paths = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .map((file) => 'test/${file.uri.pathSegments.last}')
        .toList(growable: false)
      ..sort();
    return paths;
  }

  Duration _remaining(DateTime deadline) {
    final remaining = deadline.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      throw TimeoutException('FlutterDesign action timeout budget exhausted.');
    }
    return remaining;
  }

  Future<_CapturedProcess> _runProcess(
    _ActionSpec spec, {
    Duration? timeout,
  }) async {
    final process = await Process.start(
      spec.command.first,
      spec.command.sublist(1),
      workingDirectory: spec.workingDirectory,
      runInShell: Platform.isWindows,
    );
    final stdoutFuture = process.stdout.transform(utf8.decoder).join();
    final stderrFuture = process.stderr.transform(utf8.decoder).join();
    int exitCode;
    try {
      exitCode = timeout == null
          ? await process.exitCode
          : await process.exitCode.timeout(timeout);
    } on TimeoutException {
      process.kill();
      await process.exitCode;
      rethrow;
    }
    return _CapturedProcess(
      exitCode: exitCode,
      stdout: await stdoutFuture,
      stderr: await stderrFuture,
    );
  }

  List<String> _artifactsFor(
    FlutterDesignAction action,
    String workingDirectory,
  ) {
    final candidates = switch (action) {
      FlutterDesignAction.buildAndroidRelease => <String>[
          _join(workingDirectory, 'build/app/outputs/flutter-apk'),
        ],
      FlutterDesignAction.buildAndroidReleaseSlim => <String>[
          _join(workingDirectory, 'build/app/outputs/flutter-apk'),
          _join(workingDirectory, 'verification/android-symbols'),
        ],
      FlutterDesignAction.buildWindowsRelease => <String>[
          _join(workingDirectory, 'build/windows/x64/runner/Release'),
        ],
      FlutterDesignAction.buildBlankWindowsRelease => <String>[
          _join(workingDirectory, 'build/windows/x64/runner/Release'),
        ],
      _ => const <String>[],
    };
    return <String>[
      for (final path in candidates)
        if (FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound)
          path,
    ];
  }

  _ActionSpec _spec(FlutterDesignAction action) {
    return switch (action) {
      FlutterDesignAction.resolveWorkspace => _root(<String>[
          'flutter',
          'pub',
          'get',
        ]),
      FlutterDesignAction.formatCheck => _root(<String>[
          'dart',
          'format',
          '--output=none',
          '--set-exit-if-changed',
          '.',
        ]),
      FlutterDesignAction.analyzeUi => _root(<String>[
          'flutter',
          'analyze',
          'packages/flutter_design_ui',
        ]),
      FlutterDesignAction.testUi => _root(<String>[
          'flutter',
          'test',
          'packages/flutter_design_ui/test',
        ]),
      FlutterDesignAction.analyzeWorkspace => _root(<String>[
          'flutter',
          'analyze',
          'packages/flutter_design_workspace',
        ]),
      FlutterDesignAction.testWorkspace => _root(<String>[
          'flutter',
          'test',
          'packages/flutter_design_workspace/test',
        ]),
      FlutterDesignAction.resolveConsumerSmoke => _consumer(<String>[
          'flutter',
          'pub',
          'get',
        ]),
      FlutterDesignAction.analyzeConsumerSmoke => _consumer(<String>[
          'flutter',
          'analyze',
        ]),
      FlutterDesignAction.testConsumerSmoke => _consumer(<String>[
          'flutter',
          'test',
          '--no-pub',
        ]),
      FlutterDesignAction.analyzeRoot => _root(<String>[
          'flutter',
          'analyze',
        ]),
      FlutterDesignAction.testRoot => _root(<String>[
          'flutter',
          'test',
          '--no-pub',
          '--concurrency=1',
        ]),
      FlutterDesignAction.resolveTemplate => _template(<String>[
          'flutter',
          'pub',
          'get',
        ]),
      FlutterDesignAction.analyzeTemplate => _template(<String>[
          'flutter',
          'analyze',
        ]),
      FlutterDesignAction.testTemplate => _template(<String>[
          'flutter',
          'test',
          '--no-pub',
        ]),
      FlutterDesignAction.syncTemplateArchive => _root(<String>[
          'pwsh',
          '-NoProfile',
          '-File',
          'command/Sync-FlutterDesignTemplate.ps1',
          '-Sync',
        ]),
      FlutterDesignAction.verifyTemplateArchive => _root(<String>[
          'pwsh',
          '-NoProfile',
          '-File',
          'command/Sync-FlutterDesignTemplate.ps1',
        ]),
      FlutterDesignAction.verifyKotlinSkill => _root(<String>[
          'pwsh',
          '-NoProfile',
          '-File',
          'artifacts/kotlin-app-design/scripts/verify_skill.ps1',
        ]),
      FlutterDesignAction.buildAndroidRelease => _root(<String>[
          'flutter',
          'build',
          'apk',
          '--release',
        ]),
      FlutterDesignAction.buildAndroidReleaseSlim => _root(<String>[
          'flutter',
          'build',
          'apk',
          '--release',
          '--split-per-abi',
          '--obfuscate',
          '--split-debug-info=${_join(projectRoot, 'verification/android-symbols')}',
          '--tree-shake-icons',
        ]),
      FlutterDesignAction.buildWindowsRelease => _windowsOnly(
          action,
          projectRoot,
          <String>['flutter', 'build', 'windows', '--release'],
        ),
      FlutterDesignAction.buildBlankWindowsRelease => _windowsOnly(
          action,
          templateRoot,
          <String>['flutter', 'build', 'windows', '--release'],
        ),
    };
  }

  _ActionSpec _root(List<String> command) =>
      _ActionSpec(command, projectRoot);

  _ActionSpec _template(List<String> command) =>
      _ActionSpec(command, templateRoot);

  _ActionSpec _consumer(List<String> command) =>
      _ActionSpec(command, consumerSmokeRoot);

  _ActionSpec _windowsOnly(
    FlutterDesignAction action,
    String workingDirectory,
    List<String> command,
  ) {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        '${action.name} is only available on Windows.',
      );
    }
    return _ActionSpec(command, workingDirectory);
  }

  static String _defaultProjectRoot() {
    final script = File.fromUri(Platform.script).absolute;
    return script.parent.parent.path;
  }

  static String _join(String root, String child) =>
      root.endsWith(Platform.pathSeparator)
          ? '$root$child'
          : '$root${Platform.pathSeparator}$child';
}

final class _CapturedProcess {
  const _CapturedProcess({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;
}

final class _ActionSpec {
  const _ActionSpec(this.command, this.workingDirectory);

  final List<String> command;
  final String workingDirectory;
}

FlutterDesignAction parseFlutterDesignAction(String value) {
  for (final action in FlutterDesignAction.values) {
    if (action.name.toLowerCase() == value.toLowerCase()) return action;
  }
  throw ArgumentError.value(
    value,
    'action',
    'Unknown FlutterDesign domain action.',
  );
}
