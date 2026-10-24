import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../platform/app_rules_export.dart';
import '../platform/app_rules_override_storage.dart';
import 'app_rules_catalog.dart';

/// Shared state for browsing, editing and exporting every package rule.
///
/// Repository metadata is immutable. Edits are keyed by the canonical rule id,
/// so a shared rule has one override regardless of how many subjects use it.
class AppRulesController extends ChangeNotifier {
  AppRulesController({
    AssetBundle? bundle,
    AppRulesOverrideStorage? storage,
    AppRulesExporter? exporter,
    DateTime Function()? clock,
  }) : _bundle = bundle ?? rootBundle,
       _storage = storage ?? SharedPreferencesAppRulesOverrideStorage(),
       _exporter = exporter ?? createAppRulesExporter(),
       _clock = clock ?? DateTime.now;

  final AssetBundle _bundle;
  final AppRulesOverrideStorage _storage;
  final AppRulesExporter _exporter;
  final DateTime Function() _clock;

  AppRulesCatalog? _catalog;
  Map<String, AppRuleOverride> _overrides = <String, AppRuleOverride>{};
  String _query = '';
  AppRuleSubjectKind? _kindFilter;
  String? _selectedSubjectId;
  String? _selectedRuleId;
  String? _draft;
  bool _loading = false;
  String? _error;
  String? _lastExportDestination;
  bool _lastExportWasDownload = false;

  bool get loading => _loading;
  String? get error => _error;
  AppRulesCatalog? get catalog => _catalog;
  String get query => _query;
  AppRuleSubjectKind? get kindFilter => _kindFilter;
  String? get lastExportDestination => _lastExportDestination;
  bool get lastExportWasDownload => _lastExportWasDownload;
  int get editedRuleCount => _catalog?.editedRuleCount ?? 0;

  List<AppRuleSubject> get visibleSubjects =>
      _catalog?.search(_query, kind: _kindFilter) ?? const <AppRuleSubject>[];

  AppRuleSubject? get selectedSubject =>
      _catalog?.subjectById(_selectedSubjectId);

  List<AppRuleDefinition> get selectedRules {
    final subject = selectedSubject;
    return subject == null
        ? const <AppRuleDefinition>[]
        : _catalog!.rulesFor(subject);
  }

  AppRuleDefinition? get selectedRule => _catalog?.ruleById(_selectedRuleId);

  String? get draft => _draft;
  bool get hasUnsavedChanges {
    final rule = selectedRule;
    return rule != null && _draft != null && _draft != rule.text;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final canonical = await AppRulesCatalog.load(_bundle);
      _overrides = await _storage.load();
      _catalog = canonical.withOverrides(_overrides);
      _selectedSubjectId = _firstOrNull(_catalog!.subjects)?.id;
      final firstSubject = selectedSubject;
      _selectedRuleId = firstSubject == null
          ? null
          : _firstOrNull(_catalog!.rulesFor(firstSubject))?.id;
      _draft = selectedRule?.text;
    } catch (error, stackTrace) {
      _error = '$error';
      debugPrint('加载规则目录失败: $error\n$stackTrace');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    if (_query == value) return;
    _query = value;
    notifyListeners();
  }

  void setKindFilter(AppRuleSubjectKind? value) {
    if (_kindFilter == value) return;
    _kindFilter = value;
    notifyListeners();
  }

  void selectSubject(String subjectId) {
    if (_selectedSubjectId == subjectId) return;
    _selectedSubjectId = subjectId;
    final subject = selectedSubject;
    _selectedRuleId = subject == null
        ? null
        : _firstOrNull(_catalog!.rulesFor(subject))?.id;
    _draft = selectedRule?.text;
    notifyListeners();
  }

  void selectRule(String ruleId) {
    if (_selectedRuleId == ruleId) return;
    _selectedRuleId = ruleId;
    _draft = selectedRule?.text;
    notifyListeners();
  }

  void updateDraft(String value) {
    final wasDirty = hasUnsavedChanges;
    _draft = value;
    if (wasDirty != hasUnsavedChanges) notifyListeners();
  }

  Future<void> saveDraft([String? value]) async {
    final rule = selectedRule;
    if (rule == null) return;
    final text = value ?? _draft ?? rule.text;
    final next = Map<String, AppRuleOverride>.of(_overrides);
    if (text == rule.originalText) {
      next.remove(rule.id);
    } else {
      next[rule.id] = AppRuleOverride(text: text, updatedAt: _clock());
    }
    await _storage.save(next);
    _overrides = next;
    _reapplyOverrides();
    _draft = selectedRule?.text;
    notifyListeners();
  }

  Future<void> resetSelectedRule() async {
    final rule = selectedRule;
    if (rule == null) return;
    final next = Map<String, AppRuleOverride>.of(_overrides)..remove(rule.id);
    await _storage.save(next);
    _overrides = next;
    _reapplyOverrides();
    _draft = selectedRule?.text;
    notifyListeners();
  }

  Future<AppRulesExportResult> exportAll() async {
    final catalog = _catalog;
    if (catalog == null) {
      throw StateError('规则目录尚未加载。');
    }
    final now = _clock();
    final stamp =
        '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}-'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final result = await _exporter.exportJson(
      fileName: 'flutter-design-rules-${catalog.packageVersion}-$stamp.json',
      contents: catalog.buildBundleJson(now),
    );
    _lastExportDestination = result.destination;
    _lastExportWasDownload = result.isBrowserDownload;
    notifyListeners();
    return result;
  }

  String buildBundleJson() {
    final catalog = _catalog;
    if (catalog == null) {
      throw StateError('规则目录尚未加载。');
    }
    return catalog.buildBundleJson(_clock());
  }

  void _reapplyOverrides() {
    final base = _catalog;
    if (base == null) return;
    _catalog = base.withOverrides(_overrides);
  }
}

T? _firstOrNull<T>(Iterable<T> values) {
  final iterator = values.iterator;
  return iterator.moveNext() ? iterator.current : null;
}
