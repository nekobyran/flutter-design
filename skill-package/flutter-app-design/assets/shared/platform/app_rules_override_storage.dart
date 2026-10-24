import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../rules/app_rules_catalog.dart';

/// Persistence boundary for user edits to package-owned rules.
abstract interface class AppRulesOverrideStorage {
  Future<Map<String, AppRuleOverride>> load();

  Future<void> save(Map<String, AppRuleOverride> overrides);
}

/// Stores one versioned JSON map keyed by the canonical rule id.
///
/// Repository metadata stays read-only. User edits survive app restarts and
/// are exported separately for review before becoming package defaults.
class SharedPreferencesAppRulesOverrideStorage
    implements AppRulesOverrideStorage {
  SharedPreferencesAppRulesOverrideStorage({
    this.storageKey = 'flutter_design.rules.overrides.v1',
    SharedPreferencesAsync? preferences,
  }) : _injectedPreferences = preferences;

  final String storageKey;
  final SharedPreferencesAsync? _injectedPreferences;
  late final SharedPreferencesAsync _preferences =
      _injectedPreferences ?? SharedPreferencesAsync();

  @override
  Future<Map<String, AppRuleOverride>> load() async {
    final source = await _preferences.getString(storageKey);
    if (source == null || source.isEmpty) {
      return <String, AppRuleOverride>{};
    }
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('规则编辑存储必须是 JSON 对象。');
    }
    return {
      for (final entry in decoded.entries)
        if (entry.value is Map)
          entry.key: AppRuleOverride.fromJson(
            (entry.value as Map).map((key, value) => MapEntry('$key', value)),
          ),
    };
  }

  @override
  Future<void> save(Map<String, AppRuleOverride> overrides) {
    return _preferences.setString(
      storageKey,
      jsonEncode({
        for (final entry in overrides.entries) entry.key: entry.value.toJson(),
      }),
    );
  }
}
