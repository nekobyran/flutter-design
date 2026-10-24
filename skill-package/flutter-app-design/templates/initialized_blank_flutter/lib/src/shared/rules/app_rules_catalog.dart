import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../catalog/app_solution_catalog.dart';

const String appComponentIndexAsset =
    'skill-package/flutter-app-design/component_index.json';
const String appComponentRequirementsAsset =
    'components/component_requirements.json';
const String appSolutionCatalogSource =
    'lib/src/shared/catalog/app_solution_catalog.dart';

enum AppRuleSubjectKind { component, plugin }

@immutable
class AppRuleSubject {
  const AppRuleSubject({
    required this.id,
    required this.kind,
    required this.chineseName,
    required this.englishName,
    required this.version,
    required this.category,
    required this.usage,
    required this.sourcePath,
    required this.publicImport,
    required this.platforms,
    required this.requirementIds,
    required this.usageRuleId,
  });

  final String id;
  final AppRuleSubjectKind kind;
  final String chineseName;
  final String englishName;
  final String version;
  final String category;
  final String usage;
  final String sourcePath;
  final String publicImport;
  final List<String> platforms;
  final List<String> requirementIds;
  final String usageRuleId;

  String get identity => '$chineseName · $englishName';

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'chineseName': chineseName,
    'englishName': englishName,
    'version': version,
    'category': category,
    'usage': usage,
    'sourcePath': sourcePath,
    'publicImport': publicImport,
    'platforms': platforms,
    'requirementIds': requirementIds,
    'usageRuleId': usageRuleId,
  };

  AppRuleSubject withUsage(String value) {
    return AppRuleSubject(
      id: id,
      kind: kind,
      chineseName: chineseName,
      englishName: englishName,
      version: version,
      category: category,
      usage: value,
      sourcePath: sourcePath,
      publicImport: publicImport,
      platforms: platforms,
      requirementIds: requirementIds,
      usageRuleId: usageRuleId,
    );
  }
}

@immutable
class AppRuleDefinition {
  const AppRuleDefinition({
    required this.id,
    required this.source,
    required this.section,
    required this.ruleType,
    required this.originalText,
    required this.text,
    required this.edited,
    required this.updatedAt,
    required this.appliesTo,
    required this.pointer,
  });

  final String id;
  final String source;
  final String section;
  final String ruleType;
  final String originalText;
  final String text;
  final bool edited;
  final DateTime? updatedAt;

  /// Subject ids, or `*` when the rule applies to every subject.
  final List<String> appliesTo;

  /// Location of the source field, for example `components.AppTextEditor.usage`.
  final String pointer;

  AppRuleDefinition withOverride(AppRuleOverride? override) {
    if (override == null) {
      return AppRuleDefinition(
        id: id,
        source: source,
        section: section,
        ruleType: ruleType,
        originalText: originalText,
        text: originalText,
        edited: false,
        updatedAt: null,
        appliesTo: appliesTo,
        pointer: pointer,
      );
    }
    return AppRuleDefinition(
      id: id,
      source: source,
      section: section,
      ruleType: ruleType,
      originalText: originalText,
      text: override.text,
      edited: override.text != originalText,
      updatedAt: override.updatedAt,
      appliesTo: appliesTo,
      pointer: pointer,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'source': source,
    'section': section,
    'ruleType': ruleType,
    'originalText': originalText,
    'text': text,
    'edited': edited,
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
    'appliesTo': appliesTo,
    'pointer': pointer,
  };
}

@immutable
class AppRuleOverride {
  const AppRuleOverride({required this.text, required this.updatedAt});

  final String text;
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'text': text,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory AppRuleOverride.fromJson(Map<String, dynamic> json) {
    return AppRuleOverride(
      text: json['text'] as String? ?? '',
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

/// Canonical rule catalog assembled from the package metadata and the plugin
/// solution catalog. The showcase reads this model and never parses assets.
class AppRulesCatalog {
  const AppRulesCatalog({
    required this.packageVersion,
    required this.metadataSchemaVersion,
    required this.subjects,
    required this.rules,
  });

  final String packageVersion;
  final int metadataSchemaVersion;
  final List<AppRuleSubject> subjects;
  final List<AppRuleDefinition> rules;

  static Future<AppRulesCatalog> load(AssetBundle bundle) async {
    final index = _decodeObject(
      await _readAsset(bundle, appComponentIndexAsset),
      appComponentIndexAsset,
    );
    final requirements = _decodeObject(
      await _readAsset(bundle, appComponentRequirementsAsset),
      appComponentRequirementsAsset,
    );
    return build(index: index, requirements: requirements);
  }

  @visibleForTesting
  static AppRulesCatalog build({
    required Map<String, dynamic> index,
    required Map<String, dynamic> requirements,
  }) {
    final packageVersion =
        (index['version'] as String?)?.trim().isNotEmpty == true
        ? index['version'] as String
        : 'unknown';
    final components = _map(requirements['components']);
    final ruleBlocks = _map(requirements['ruleBlocks']);
    final appliesTo = <String, Set<String>>{};
    final subjects = <AppRuleSubject>[];
    final usageRules = <String, AppRuleDefinition>{};

    final indexedComponents = <Map<String, dynamic>>[
      for (final raw in _list(index['app_owned_components'])) _map(raw),
      for (final raw in _list(index['standard_components'])) _map(raw),
    ];
    for (final component in indexedComponents) {
      final name = _string(component['name']);
      final policy = _map(components[name]);
      final subjectId = 'component/$name';
      final usageRuleId = '$subjectId:usage';
      final usage = _string(
        policy['usage'] ?? component['notes'],
        fallback: '未提供用途说明。',
      );
      final requirementIds = <String>[
        usageRuleId,
        ..._strings(policy['requirementIds']),
      ];
      for (final ruleId in requirementIds) {
        appliesTo.putIfAbsent(ruleId, () => <String>{}).add(subjectId);
      }
      usageRules[usageRuleId] = AppRuleDefinition(
        id: usageRuleId,
        source: appComponentRequirementsAsset,
        section: '用途说明',
        ruleType: 'ongoing',
        originalText: usage,
        text: usage,
        edited: false,
        updatedAt: null,
        appliesTo: List<String>.unmodifiable(<String>[subjectId]),
        pointer: 'components.$name.usage',
      );
      subjects.add(
        AppRuleSubject(
          id: subjectId,
          kind: AppRuleSubjectKind.component,
          chineseName: _string(component['chineseName'], fallback: name),
          englishName: _string(component['englishName'], fallback: name),
          version: packageVersion,
          category: _string(component['category'], fallback: 'component'),
          usage: usage,
          sourcePath: _string(policy['sourcePath'] ?? component['asset']),
          publicImport: _string(policy['publicImport']),
          platforms: _map(policy['platforms']).keys.toList()..sort(),
          requirementIds: requirementIds,
          usageRuleId: usageRuleId,
        ),
      );
    }

    final pluginAggregates = <String, _PluginAggregate>{};
    final pluginRules = <String, AppRuleDefinition>{};
    for (final entry in appSolutionCatalog) {
      final ruleId = 'plugin/${entry.id}:solution';
      final entrySubjectIds = <String>[];
      for (final plugin in entry.plugins) {
        final pluginId = 'plugin/${_slug(plugin.englishName)}';
        final aggregate = pluginAggregates.putIfAbsent(
          pluginId,
          () => _PluginAggregate(
            id: pluginId,
            chineseName: plugin.chineseName,
            englishName: plugin.englishName,
            version:
                plugin.version ??
                (plugin.kind.startsWith('包内') ? packageVersion : 'unversioned'),
            kind: plugin.kind,
            description: plugin.description,
            sourcePath: appSolutionCatalogSource,
            publicImport: '',
            platforms: const <String>[],
          ),
        );
        aggregate.requirementIds.add(ruleId);
        entrySubjectIds.add(pluginId);
        appliesTo.putIfAbsent(ruleId, () => <String>{}).add(pluginId);
      }
      pluginRules[ruleId] = AppRuleDefinition(
        id: ruleId,
        source: appSolutionCatalogSource,
        section: entry.title,
        ruleType: 'ongoing',
        originalText: entry.solution,
        text: entry.solution,
        edited: false,
        updatedAt: null,
        appliesTo: List<String>.unmodifiable(entrySubjectIds),
        pointer: 'solutionCatalog.${entry.id}.solution',
      );
    }

    final pluginMetadata = _map(requirements['plugins']);
    for (final entry in pluginMetadata.entries) {
      final config = _map(entry.value);
      final englishName = _string(config['englishName'], fallback: entry.key);
      final pluginId = 'plugin/${_slug(englishName)}';
      final aggregate = pluginAggregates.putIfAbsent(
        pluginId,
        () => _PluginAggregate(
          id: pluginId,
          chineseName: englishName,
          englishName: englishName,
          version: packageVersion,
          kind: 'plugin',
          description: '',
          sourcePath: _string(config['sourcePath']),
          publicImport: _string(config['publicImport']),
          platforms: _map(config['platforms']).keys.toList()..sort(),
        ),
      );
      aggregate.mergeMetadata(config: config, packageVersion: packageVersion);
      final metadataRequirementIds = _strings(config['requirementIds']);
      aggregate.requirementIds.addAll(metadataRequirementIds);
      for (final ruleId in metadataRequirementIds) {
        appliesTo.putIfAbsent(ruleId, () => <String>{}).add(pluginId);
      }
    }

    for (final aggregate in pluginAggregates.values) {
      final usageRuleId = aggregate.requirementIds.firstWhere(
        (id) => id.endsWith(':usage'),
        orElse: () => '',
      );
      subjects.add(
        AppRuleSubject(
          id: aggregate.id,
          kind: AppRuleSubjectKind.plugin,
          chineseName: aggregate.chineseName,
          englishName: aggregate.englishName,
          version: aggregate.version,
          category: aggregate.kind,
          usage: aggregate.description,
          sourcePath: aggregate.sourcePath,
          publicImport: aggregate.publicImport,
          platforms: aggregate.platforms,
          requirementIds: List<String>.unmodifiable(aggregate.requirementIds),
          usageRuleId: usageRuleId,
        ),
      );
    }

    final rules = <AppRuleDefinition>[];
    for (final entry in ruleBlocks.entries) {
      final block = _map(entry.value);
      if (block.isEmpty) continue;
      final pluginUsagePrefix = 'plugin/';
      final pluginUsageSuffix = ':usage';
      final isPluginUsage =
          entry.key.startsWith(pluginUsagePrefix) &&
          entry.key.endsWith(pluginUsageSuffix);
      rules.add(
        AppRuleDefinition(
          id: entry.key,
          source: _string(block['source']),
          section: _string(block['section']),
          ruleType: _string(block['ruleType'], fallback: 'ongoing'),
          originalText: _string(block['text']),
          text: _string(block['text']),
          edited: false,
          updatedAt: null,
          appliesTo: List<String>.unmodifiable(
            appliesTo[entry.key] ?? const <String>[],
          ),
          pointer: isPluginUsage
              ? 'plugins.'
                    '${entry.key.substring(pluginUsagePrefix.length, entry.key.length - pluginUsageSuffix.length)}'
                    '.usage'
              : 'ruleBlocks.${entry.key}',
        ),
      );
    }
    rules.addAll(pluginRules.values);
    rules.addAll(usageRules.values);
    final basicRequirements = _strings(requirements['basicRequirements']);
    for (var index = 0; index < basicRequirements.length; index++) {
      rules.add(
        AppRuleDefinition(
          id: 'basic/${index + 1}',
          source: appComponentRequirementsAsset,
          section: '基础要求',
          ruleType: 'ongoing',
          originalText: basicRequirements[index],
          text: basicRequirements[index],
          edited: false,
          updatedAt: null,
          appliesTo: const <String>['*'],
          pointer: 'basicRequirements[$index]',
        ),
      );
    }

    final ids = rules.map((rule) => rule.id).toSet();
    if (ids.length != rules.length) {
      throw StateError('规则 ID 必须唯一，发现重复项。');
    }
    subjects.sort((a, b) {
      final kind = a.kind.index.compareTo(b.kind.index);
      if (kind != 0) return kind;
      return a.englishName.toLowerCase().compareTo(b.englishName.toLowerCase());
    });
    return AppRulesCatalog(
      packageVersion: packageVersion,
      metadataSchemaVersion:
          int.tryParse('${requirements['schemaVersion']}') ?? 1,
      subjects: List<AppRuleSubject>.unmodifiable(subjects),
      rules: List<AppRuleDefinition>.unmodifiable(rules),
    );
  }

  AppRulesCatalog withOverrides(Map<String, AppRuleOverride> overrides) {
    final nextRules = <AppRuleDefinition>[
      for (final rule in rules) rule.withOverride(overrides[rule.id]),
    ];
    final byId = <String, AppRuleDefinition>{
      for (final rule in nextRules) rule.id: rule,
    };
    return AppRulesCatalog(
      packageVersion: packageVersion,
      metadataSchemaVersion: metadataSchemaVersion,
      subjects: List<AppRuleSubject>.unmodifiable([
        for (final subject in subjects)
          subject.withUsage(byId[subject.usageRuleId]?.text ?? subject.usage),
      ]),
      rules: List<AppRuleDefinition>.unmodifiable(nextRules),
    );
  }

  AppRuleDefinition? ruleById(String? id) {
    if (id == null) return null;
    for (final rule in rules) {
      if (rule.id == id) return rule;
    }
    return null;
  }

  AppRuleSubject? subjectById(String? id) {
    if (id == null) return null;
    for (final subject in subjects) {
      if (subject.id == id) return subject;
    }
    return null;
  }

  List<AppRuleDefinition> rulesFor(AppRuleSubject subject) {
    final ids = subject.requirementIds.toSet();
    return List<AppRuleDefinition>.unmodifiable([
      for (final rule in rules)
        if (ids.contains(rule.id) || rule.appliesTo.contains('*')) rule,
    ]);
  }

  List<AppRuleSubject> search(String query, {AppRuleSubjectKind? kind}) {
    final needle = query.trim().toLowerCase();
    return List<AppRuleSubject>.unmodifiable([
      for (final subject in subjects)
        if ((kind == null || subject.kind == kind) &&
            (needle.isEmpty || _matches(subject, needle)))
          subject,
    ]);
  }

  bool _matches(AppRuleSubject subject, String needle) {
    if (subject.chineseName.toLowerCase().contains(needle) ||
        subject.englishName.toLowerCase().contains(needle) ||
        subject.category.toLowerCase().contains(needle) ||
        subject.usage.toLowerCase().contains(needle)) {
      return true;
    }
    return rulesFor(subject).any(
      (rule) =>
          rule.id.toLowerCase().contains(needle) ||
          rule.section.toLowerCase().contains(needle) ||
          rule.text.toLowerCase().contains(needle),
    );
  }

  int get editedRuleCount => rules.where((rule) => rule.edited).length;

  String buildBundleJson(DateTime generatedAt) {
    final payload = <String, dynamic>{
      'schemaVersion': 1,
      'kind': 'flutter_design.rules.bundle',
      'generatedAt': generatedAt.toUtc().toIso8601String(),
      'package': {
        'name': 'flutter_design',
        'version': packageVersion,
        'metadataSchemaVersion': metadataSchemaVersion,
      },
      'sources': {
        'componentIndex': appComponentIndexAsset,
        'componentRequirements': appComponentRequirementsAsset,
        'pluginCatalog': appSolutionCatalogSource,
      },
      'counts': {
        'components': subjects
            .where((subject) => subject.kind == AppRuleSubjectKind.component)
            .length,
        'plugins': subjects
            .where((subject) => subject.kind == AppRuleSubjectKind.plugin)
            .length,
        'rules': rules.length,
        'editedRules': editedRuleCount,
      },
      'subjects': [for (final subject in subjects) subject.toJson()],
      'rules': [for (final rule in rules) rule.toJson()],
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }
}

class _PluginAggregate {
  _PluginAggregate({
    required this.id,
    required this.chineseName,
    required this.englishName,
    required this.version,
    required this.kind,
    required this.description,
    required this.sourcePath,
    required this.publicImport,
    required this.platforms,
  });

  final String id;
  String chineseName;
  String englishName;
  String version;
  String kind;
  String description;
  String sourcePath;
  String publicImport;
  List<String> platforms;
  final Set<String> requirementIds = <String>{};

  void mergeMetadata({
    required Map<String, dynamic> config,
    required String packageVersion,
  }) {
    chineseName = _string(config['chineseName'], fallback: chineseName);
    englishName = _string(config['englishName'], fallback: englishName);
    version = _string(config['version'], fallback: version);
    kind = _string(config['category'] ?? config['kind'], fallback: kind);
    sourcePath = _string(config['sourcePath'], fallback: sourcePath);
    publicImport = _string(config['publicImport'], fallback: publicImport);
    final declaredPlatforms = _map(config['platforms']).keys.toList()..sort();
    if (declaredPlatforms.isNotEmpty) platforms = declaredPlatforms;
    final usage = _string(config['usage']);
    if (usage.isNotEmpty) {
      description = usage;
    }
    if (version.isEmpty) version = packageVersion;
  }
}

Future<String> _readAsset(AssetBundle bundle, String path) async {
  const packagePrefix = 'packages/flutter_design/';
  try {
    return await bundle.loadString('$packagePrefix$path');
  } on FlutterError {
    return bundle.loadString(path);
  }
}

Map<String, dynamic> _decodeObject(String source, String assetPath) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw FormatException('$assetPath 必须是 JSON 对象。');
  }
  return decoded;
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry('$key', item));
  }
  return const <String, dynamic>{};
}

List<Object?> _list(Object? value) => value is List ? value : const <Object?>[];

List<String> _strings(Object? value) =>
    List<String>.unmodifiable([for (final item in _list(value)) '$item']);

String _string(Object? value, {String fallback = ''}) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

String _slug(String value) {
  final normalized = value
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return normalized.isEmpty ? 'unnamed' : normalized;
}
