import 'dart:convert';
import 'dart:io';

/// Result of synchronizing one consumer with the FlutterDesign checkout.
class FlutterDesignUpdateResult {
  const FlutterDesignUpdateResult({
    required this.projectRoot,
    required this.packageRoot,
    required this.dependencyState,
    required this.dependencyChanged,
    required this.dryRun,
    required this.templateProjects,
    required this.templateForks,
    required this.pubGetCompleted,
  });

  final String projectRoot;
  final String packageRoot;

  /// `added`, `current`, `fork`, `template` or `unresolved`.
  final String dependencyState;
  final bool dependencyChanged;
  final bool dryRun;
  final int templateProjects;
  final List<String> templateForks;
  final bool pubGetCompleted;

  Map<String, Object?> toJson() => <String, Object?>{
    'projectRoot': projectRoot,
    'packageRoot': packageRoot,
    'dependencyState': dependencyState,
    'dependencyChanged': dependencyChanged,
    'dryRun': dryRun,
    'templateProjects': templateProjects,
    'templateForks': templateForks,
    'pubGetCompleted': pubGetCompleted,
  };
}

/// Updates a consumer through the package dependency used by its imports.
///
/// Pub owns dependency resolution. The resolved location of `flutter_design`
/// comes from `.dart_tool/package_config.json`, and a consumer without the
/// dependency gets it through `dart pub add`, so YAML stays Pub's business.
/// A consumer that already resolves the package somewhere else is a
/// deliberate fork and keeps both its dependency and its template files.
/// Template-owned shell files go through the existing ownership-aware
/// `update_standard_template.ps1`.
class FlutterDesignUpdater {
  const FlutterDesignUpdater({
    required this.projectRoot,
    required this.packageRoot,
    this.skillRoot,
    this.flutterExecutable,
    this.dartExecutable,
    this.pwshExecutable,
  });

  final String projectRoot;
  final String packageRoot;
  final String? skillRoot;
  final String? flutterExecutable;
  final String? dartExecutable;
  final String? pwshExecutable;

  Future<FlutterDesignUpdateResult> run({
    bool dryRun = false,
    bool syncTemplate = true,
    bool runPubGet = true,
  }) async {
    final project = Directory(projectRoot).absolute;
    final package = Directory(packageRoot).absolute;
    final pubspec = File('${project.path}/pubspec.yaml');
    if (!await pubspec.exists()) {
      throw StateError(
        'Flutter project pubspec.yaml was not found: ${pubspec.path}',
      );
    }
    if (!await File('${package.path}/pubspec.yaml').exists()) {
      throw StateError(
        'FlutterDesign package pubspec.yaml was not found: ${package.path}',
      );
    }

    final declared = _declaresDependency(await pubspec.readAsString());
    // A template-initialized project owns copied component files and has no
    // package dependency; its updates flow through the ownership updater only.
    final templateProject = await File(
      '${project.path}/.flutter-app-design-init.json',
    ).exists();
    var pubGetCompleted = false;
    var added = false;
    // A declared dependency that Pub already resolves somewhere else is a
    // deliberate fork: leave the consumer alone instead of re-pointing it.
    var resolved = declared ? await _resolvedPackage(project) : null;
    var dependencyFork =
        declared && resolved != null && !_samePath(resolved, package.path);
    if (!declared && !templateProject) {
      added = true;
      if (!dryRun) {
        await _dart(project.path, <String>[
          'pub',
          'add',
          '--directory',
          project.path,
          'flutter_design@{path: ${package.path.replaceAll('\\', '/')}}',
        ]);
        pubGetCompleted = true;
      }
    } else if (runPubGet && !dryRun && !dependencyFork) {
      await _flutter(project.path, const <String>['pub', 'get']);
      pubGetCompleted = true;
    }

    // After Pub wrote the lock/config, ask Pub again where the package lands.
    if (added || (declared && pubGetCompleted)) {
      resolved = await _resolvedPackage(project);
      dependencyFork = resolved != null && !_samePath(resolved, package.path);
    }
    final state = added
        ? 'added'
        : templateProject && !declared
        ? 'template'
        : dependencyFork
        ? 'fork'
        : resolved == null
        ? 'unresolved'
        : 'current';

    final template = await _templateResult(
      project.path,
      package.path,
      dryRun: dryRun,
      syncTemplate: syncTemplate && !dependencyFork,
    );
    return _result(
      project,
      package,
      state,
      added,
      dryRun,
      template,
      pubGetCompleted,
    );
  }

  /// Whether the consumer declares `flutter_design` itself. Pub owns the
  /// dependency syntax; only the presence of the key matters here, because a
  /// missing declaration is what `dart pub add` has to fill in.
  bool _declaresDependency(String pubspec) => RegExp(
    r'^[ \t]+flutter_design[ \t]*:',
    multiLine: true,
  ).hasMatch(pubspec);

  FlutterDesignUpdateResult _result(
    Directory project,
    Directory package,
    String state,
    bool dependencyChanged,
    bool dryRun,
    _TemplateResult template,
    bool pubGetCompleted,
  ) => FlutterDesignUpdateResult(
    projectRoot: project.path,
    packageRoot: package.path,
    dependencyState: state,
    dependencyChanged: dependencyChanged,
    dryRun: dryRun,
    templateProjects: template.projects,
    templateForks: template.forks,
    pubGetCompleted: pubGetCompleted,
  );

  /// Location Pub resolved for `flutter_design`, or null when the consumer
  /// does not resolve the package.
  Future<String?> _resolvedPackage(Directory project) async {
    final config = File('${project.path}/.dart_tool/package_config.json');
    if (!await config.exists()) {
      return null;
    }
    final decoded = jsonDecode(await config.readAsString());
    if (decoded is! Map || decoded['packages'] is! List) {
      throw StateError('Invalid package config: ${config.path}');
    }
    for (final entry in (decoded['packages'] as List)) {
      if (entry is! Map || entry['name'] != 'flutter_design') {
        continue;
      }
      final rootUri = entry['rootUri'];
      if (rootUri is! String) {
        throw StateError('package config has no rootUri for flutter_design');
      }
      final uri = Uri.parse(rootUri);
      final path = uri.isAbsolute
          ? uri.toFilePath()
          : config.parent.uri.resolveUri(uri).toFilePath();
      return Directory(path).absolute.path;
    }
    return null;
  }

  Future<_TemplateResult> _templateResult(
    String project,
    String package, {
    required bool dryRun,
    required bool syncTemplate,
  }) async {
    if (!syncTemplate) {
      return const _TemplateResult(0, <String>[]);
    }
    final skill =
        skillRoot ??
        Directory('$package/skill-package/flutter-app-design').absolute.path;
    final updater = File('$skill/tools/update_standard_template.ps1');
    if (!await updater.exists()) {
      throw StateError(
        'FlutterDesign standard template updater was not found: '
        '${updater.path}',
      );
    }
    final process = await Process.run(pwshExecutable ?? 'pwsh', <String>[
      '-NoProfile',
      '-File',
      updater.path,
      '-Root',
      project,
      '-SkillRoot',
      skill,
      if (dryRun) '-WhatIfOnly',
    ]);
    final output = '${process.stdout}${process.stderr}';
    if (process.exitCode != 0) {
      throw StateError(
        'Standard template update failed with exit code '
        '${process.exitCode}.\n$output',
      );
    }
    final results = _lastJsonArray(output);
    final baselineProjects = <String>[];
    for (final result in results) {
      if (result is Map && result['NeedsBaseline'] == true) {
        final reportedProject = result['Project'];
        baselineProjects.add(
          reportedProject is String ? reportedProject : project,
        );
      }
    }
    if (baselineProjects.isNotEmpty) {
      throw StateError(
        'Standard template update needs an ownership baseline '
        '(NeedsBaseline) for: '
        '${baselineProjects.join(', ')}. Provide '
        '.flutter-app-design-template-ownership.json, or rerun '
        '${updater.path} with -BaselineTemplateRoot <baseline-root> or '
        '-BaselineReleaseTag <release-tag>; pass -Root <project> and '
        '-SkillRoot "$skill".',
      );
    }
    final forks = <String>[];
    for (final result in results) {
      if (result is! Map) continue;
      final forked = result['ForkedFiles'];
      if (forked is List) {
        forks.addAll(forked.whereType<String>());
      }
      final dependencyOverrides = result['DependencyOverrides'];
      if (dependencyOverrides is List) {
        forks.addAll(
          dependencyOverrides.whereType<String>().map(
            (name) => 'pubspec dependency: $name',
          ),
        );
      }
      final assetOverrides = result['AssetOverrides'];
      if (assetOverrides is List) {
        forks.addAll(
          assetOverrides.whereType<String>().map(
            (path) => 'pubspec asset: $path',
          ),
        );
      }
    }
    return _TemplateResult(results.length, forks);
  }

  /// The template updater prints progress lines before its JSON array.
  List<Object?> _lastJsonArray(String output) {
    var start = -1;
    var offset = 0;
    for (final line in output.split('\n')) {
      if (line.trimLeft().startsWith('[')) {
        start = offset + (line.length - line.trimLeft().length);
      }
      offset += line.length + 1;
    }
    if (start < 0) {
      throw StateError(
        'Standard template updater returned no JSON result.\n$output',
      );
    }
    final decoded = jsonDecode(output.substring(start));
    if (decoded is! List) {
      throw StateError('Standard template updater returned an invalid result.');
    }
    return decoded;
  }

  Future<void> _flutter(String workingDirectory, List<String> arguments) =>
      _exec(flutterExecutable ?? 'flutter', arguments, workingDirectory);

  Future<void> _dart(String workingDirectory, List<String> arguments) =>
      _exec(dartExecutable ?? 'dart', arguments, workingDirectory);

  Future<void> _exec(
    String executable,
    List<String> arguments,
    String workingDirectory,
  ) async {
    final process = await Process.run(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      runInShell: Platform.isWindows,
    );
    if (process.exitCode != 0) {
      throw StateError(
        '$executable ${arguments.first} failed with exit code '
        '${process.exitCode}.\n${process.stdout}${process.stderr}',
      );
    }
  }

  bool _samePath(String left, String right) {
    String normalize(String value) =>
        value.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
    final a = normalize(left);
    final b = normalize(right);
    return Platform.isWindows ? a.toLowerCase() == b.toLowerCase() : a == b;
  }
}

class _TemplateResult {
  const _TemplateResult(this.projects, this.forks);

  final int projects;
  final List<String> forks;
}
