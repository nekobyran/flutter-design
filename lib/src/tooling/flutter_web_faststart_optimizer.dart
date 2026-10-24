import 'dart:io';

import 'web_faststart_benchmark.dart';
import 'web_faststart_template.dart';

class FlutterWebFastStartOptions {
  const FlutterWebFastStartOptions({
    required this.projectRoot,
    this.criticalAssets = const <String>[],
    this.benchmark = false,
    this.dryRun = false,
    this.timeoutSeconds = 1800,
  });

  final String projectRoot;
  final List<String> criticalAssets;
  final bool benchmark;
  final bool dryRun;
  final int timeoutSeconds;
}

class FlutterWebFastStartOptimizer {
  Future<Map<String, Object?>> optimize(
    FlutterWebFastStartOptions options,
  ) async {
    final root = Directory(options.projectRoot).absolute;
    final pubspec = File(_join(root.path, 'pubspec.yaml'));
    final indexFile = File(_join(root.path, 'web', 'index.html'));
    final bootstrapFile = File(_join(root.path, 'web', 'flutter_bootstrap.js'));

    if (!pubspec.existsSync()) {
      throw StateError(
        'Not a Flutter project: pubspec.yaml is missing under ${root.path}',
      );
    }
    if (!indexFile.existsSync()) {
      throw StateError(
        'Flutter Web is not initialized: web/index.html is missing under ${root.path}',
      );
    }

    final criticalAssets = _resolveCriticalAssetUrls(
      root,
      options.criticalAssets,
    );
    final currentIndex = indexFile.readAsStringSync();
    final nextIndex = updateFastStartIndexHtml(currentIndex, criticalAssets);
    final nextBootstrap = buildFastStartBootstrap(criticalAssets);
    final currentBootstrap = bootstrapFile.existsSync()
        ? bootstrapFile.readAsStringSync()
        : null;

    if (currentBootstrap != null &&
        !currentBootstrap.contains('flutter-design-faststart:bootstrap-v1') &&
        !currentBootstrap.contains(flutterWebFastStartMarker)) {
      throw StateError(
        'web/flutter_bootstrap.js already contains a custom bootstrap. '
        'FastStart will not overwrite unknown custom loader logic.',
      );
    }

    final changedFiles = <String>[
      if (currentIndex != nextIndex) 'web/index.html',
      if (currentBootstrap != nextBootstrap) 'web/flutter_bootstrap.js',
    ];

    if (!options.dryRun) {
      if (currentIndex != nextIndex) {
        indexFile.writeAsStringSync(nextIndex);
      }
      if (currentBootstrap != nextBootstrap) {
        bootstrapFile.writeAsStringSync(nextBootstrap);
      }
    }

    final flutterExecutable = resolveFastStartFlutterExecutable();
    final benchmarkResults = options.benchmark && !options.dryRun
        ? await benchmarkFastStartWebBuilds(
            root: root,
            flutterExecutable: flutterExecutable,
            timeoutSeconds: options.timeoutSeconds,
          )
        : <Map<String, Object?>>[];

    return <String, Object?>{
      'schemaVersion': 2,
      'projectRoot': root.path,
      'dryRun': options.dryRun,
      'applied': !options.dryRun,
      'changedFiles': changedFiles,
      'criticalAssets': criticalAssets,
      'bootstrap': <String, Object?>{
        'strategy':
            'inline bootstrap + early HTML shell + non-blocking critical '
            'preload + flutter-first-frame handoff',
        'waitsForWindowLoad': false,
        'criticalAssetsBlockRunApp': false,
        'inlineBootstrap': true,
        'shell': 'web/index.html#flutter-faststart-shell',
        'metricsGlobal': '__flutterDesignFastStartMetrics',
        'paintMetric':
            'firstContentfulPaintMs measures immediate HTML shell paint; '
            'flutterFirstFrameMs and shellRemovedMs measure Flutter handoff.',
      },
      'mainStartup': _scanMainAwaits(root),
      'benchmarkRequested': options.benchmark,
      'benchmark': benchmarkResults,
      'flutterExecutable': flutterExecutable,
    };
  }
}

List<String> _resolveCriticalAssetUrls(Directory root, List<String> values) {
  final resolved = <String>[];

  for (final raw in values) {
    final value = raw.trim();
    if (value.isEmpty) {
      continue;
    }

    final asset = value.replaceAll(r'\', '/');
    if (RegExp(r'^(?:[A-Za-z][A-Za-z0-9+.-]*:|//|/)').hasMatch(asset)) {
      resolved.add(asset);
      continue;
    }

    if (asset.startsWith('web/')) {
      final source = File(_joinParts(root.path, asset.split('/')));
      if (source.existsSync()) {
        resolved.add(asset.substring(4));
        continue;
      }
    }

    final webSource = File(
      _joinParts(_join(root.path, 'web'), asset.split('/')),
    );
    if (webSource.existsSync()) {
      resolved.add(asset);
      continue;
    }

    final flutterSource = File(_joinParts(root.path, asset.split('/')));
    if (flutterSource.existsSync()) {
      resolved.add('assets/$asset');
      continue;
    }

    resolved.add(asset);
  }

  return <String>{...resolved}.toList(growable: false);
}

Map<String, Object?> _scanMainAwaits(Directory root) {
  final mainFile = File(_join(root.path, 'lib', 'main.dart'));
  if (!mainFile.existsSync()) {
    return <String, Object?>{
      'mainFile': 'lib/main.dart',
      'found': false,
      'runAppLine': null,
      'blockingAwaits': <Object?>[],
      'scan': 'heuristic',
    };
  }

  final lines = mainFile.readAsLinesSync();
  var mainLine = -1;
  var runAppLine = -1;

  for (var index = 0; index < lines.length; index++) {
    if (mainLine < 0 &&
        RegExp(
          r'\b(?:Future<\s*void\s*>|void)?\s*main\s*\(',
        ).hasMatch(lines[index])) {
      mainLine = index;
    }
    if (mainLine >= 0 && RegExp(r'\brunApp\s*\(').hasMatch(lines[index])) {
      runAppLine = index;
      break;
    }
  }

  final awaits = <Map<String, Object?>>[];
  if (mainLine >= 0 && runAppLine > mainLine) {
    for (var index = mainLine; index < runAppLine; index++) {
      final trimmed = lines[index].trim();
      if (!trimmed.startsWith('//') &&
          RegExp(r'\bawait\b').hasMatch(lines[index])) {
        awaits.add(<String, Object?>{'line': index + 1, 'code': trimmed});
      }
    }
  }

  return <String, Object?>{
    'mainFile': 'lib/main.dart',
    'found': true,
    'runAppLine': runAppLine >= 0 ? runAppLine + 1 : null,
    'blockingAwaits': awaits,
    'scan': 'heuristic',
  };
}

String _join(String first, String second, [String? third, String? fourth]) {
  return _joinParts(first, <String>[second, ?third, ?fourth]);
}

String _joinParts(String first, Iterable<String> rest) {
  var current = first;
  for (final part in rest) {
    if (part.isEmpty) {
      continue;
    }
    current = current.endsWith(Platform.pathSeparator)
        ? current + part
        : current + Platform.pathSeparator + part;
  }
  return current;
}
