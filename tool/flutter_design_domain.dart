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
    final spec = _spec(action);
    final executable = spec.command.first;
    final args = spec.command.sublist(1);
    final result = await Process.run(
      executable,
      args,
      workingDirectory: spec.workingDirectory,
      runInShell: Platform.isWindows,
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
    return FlutterDesignActionResult(
      action: action,
      command: spec.command,
      workingDirectory: spec.workingDirectory,
      exitCode: result.exitCode,
      stdout: result.stdout as String,
      stderr: result.stderr as String,
      artifacts: _artifactsFor(action, spec.workingDirectory),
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
