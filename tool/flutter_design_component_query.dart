import 'dart:convert';
import 'dart:io';

/// One data provider for the CLI, MCP tools and MCP resources.
class FlutterDesignComponentQuery {
  FlutterDesignComponentQuery(this.projectRoot);
  final String projectRoot;

  String get _skillRoot => '$projectRoot/skill-package/flutter-app-design';

  Future<String> basicSkillText() =>
      File('$_skillRoot/SKILL.md').readAsString();

  Future<Map<String, dynamic>> query({List<String> names = const []}) async {
    final index =
        jsonDecode(
              await File('$_skillRoot/component_index.json').readAsString(),
            )
            as Map<String, dynamic>;
    final requirements =
        jsonDecode(
              await File(
                '$projectRoot/components/component_requirements.json',
              ).readAsString(),
            )
            as Map<String, dynamic>;
    final owned = (index['app_owned_components'] as List).cast<Map>();
    final standard = (index['standard_components'] as List).cast<Map>();
    final records = [...owned, ...standard];
    final policies = (requirements['components'] as Map)
        .cast<String, dynamic>();
    final ruleBlocks = (requirements['ruleBlocks'] as Map)
        .cast<String, dynamic>();
    final selectionPolicy = (index['selection_policy'] as Map)
        .cast<String, dynamic>();
    final matches = <Map<String, dynamic>>[];
    final unknown = <String>[];

    for (final name in names) {
      final normalized = name.trim().toLowerCase();
      final found = records.where((record) {
        final alternatives = [
          record['name'],
          record['chineseName'],
          record['englishName'],
        ];
        return alternatives.any(
          (value) => value.toString().toLowerCase() == normalized,
        );
      }).toList();
      if (found.isEmpty) {
        unknown.add(name);
      } else if (!matches.any(
        (record) => record['name'] == found.single['name'],
      )) {
        matches.add(found.single.cast<String, dynamic>());
      }
    }
    if (unknown.isNotEmpty) {
      throw ArgumentError(
        'Unknown FlutterDesign components: ${unknown.join(', ')}',
      );
    }

    final selected = names.isEmpty ? records : matches;
    final results = <Map<String, dynamic>>[];
    for (final record in selected) {
      final policy = (policies[record['name']] as Map).cast<String, dynamic>();
      final resolvedRules = [
        for (final ruleId in (policy['requirementIds'] as List).cast<String>())
          (ruleBlocks[ruleId] as Map).cast<String, dynamic>(),
      ];
      final platformContracts = <String, dynamic>{};
      for (final entry in (policy['platforms'] as Map).entries) {
        platformContracts[entry.key as String] = {
          ...(entry.value as Map).cast<String, dynamic>(),
          if (names.isNotEmpty)
            'requirements': resolvedRules
                .where(
                  (rule) =>
                      (rule['source'] as String).startsWith(
                        'components/guidance/${entry.key}/',
                      ) ||
                      (rule['source'] == 'public-package-contract' &&
                          entry.key == 'flutter') ||
                      (rule['source'] ==
                              'components/component_requirements.json' &&
                          entry.key == 'flutter'),
                )
                .toList(),
        };
      }
      results.add({
        ...record.cast<String, dynamic>(),
        ...policy,
        'platforms': platformContracts,
        if (names.isNotEmpty)
          'requirements': (platformContracts['flutter'] as Map)['requirements'],
      });
    }
    return {
      'schemaVersion': requirements['schemaVersion'],
      'version': index['version'],
      'componentCount': results.length,
      'selectionPolicy': selectionPolicy,
      'replacedStandardControls':
          selectionPolicy['hide_replaced_material_controls'],
      'allowStandardControls': selectionPolicy['allow_material_controls'],
      'mode': names.isEmpty ? 'list' : 'query',
      'requestedNames': names,
      'basicSkillText': await basicSkillText(),
      'basicRequirements': requirements['basicRequirements'],
      'components': results,
    };
  }
}
