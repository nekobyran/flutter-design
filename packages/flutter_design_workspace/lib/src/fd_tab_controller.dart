import 'package:flutter/foundation.dart';

import 'fd_workspace_tab.dart';

class FdTabController extends ChangeNotifier {
  FdTabController({
    Iterable<FdWorkspaceTab> tabs = const <FdWorkspaceTab>[],
    String? selectedId,
  })  : _tabs = List<FdWorkspaceTab>.of(tabs),
        _selectedId = selectedId {
    if (_tabs.isNotEmpty && _selectedId == null) {
      _selectedId = _tabs.first.id;
    }
  }

  final List<FdWorkspaceTab> _tabs;
  String? _selectedId;

  List<FdWorkspaceTab> get tabs => List<FdWorkspaceTab>.unmodifiable(_tabs);
  String? get selectedId => _selectedId;

  FdWorkspaceTab? get selectedTab {
    final id = _selectedId;
    if (id == null) return null;
    for (final tab in _tabs) {
      if (tab.id == id) return tab;
    }
    return null;
  }

  void add(FdWorkspaceTab tab, {bool select = true}) {
    if (_tabs.any((item) => item.id == tab.id)) {
      throw ArgumentError.value(tab.id, 'tab.id', 'Tab id must be unique.');
    }
    _tabs.add(tab);
    if (select || _selectedId == null) {
      _selectedId = tab.id;
    }
    notifyListeners();
  }

  void select(String id) {
    if (_selectedId == id) return;
    if (!_tabs.any((tab) => tab.id == id)) return;
    _selectedId = id;
    notifyListeners();
  }

  void reorder(String id, int targetIndex) {
    final from = _tabs.indexWhere((tab) => tab.id == id);
    if (from < 0 || _tabs.isEmpty) return;
    final clamped = targetIndex.clamp(0, _tabs.length - 1) as int;
    if (from == clamped) return;
    final tab = _tabs.removeAt(from);
    final destination = from < clamped ? clamped - 1 : clamped;
    _tabs.insert(destination.clamp(0, _tabs.length) as int, tab);
    notifyListeners();
  }

  FdWorkspaceTab? remove(String id) {
    final index = _tabs.indexWhere((tab) => tab.id == id);
    if (index < 0) return null;
    final removed = _tabs.removeAt(index);
    if (_selectedId == id) {
      if (_tabs.isEmpty) {
        _selectedId = null;
      } else {
        final nextIndex = index.clamp(0, _tabs.length - 1) as int;
        _selectedId = _tabs[nextIndex].id;
      }
    }
    notifyListeners();
    return removed;
  }

  void restore(FdWorkspaceTab tab, {int? index, bool select = true}) {
    if (_tabs.any((item) => item.id == tab.id)) return;
    final destination = (index ?? _tabs.length).clamp(0, _tabs.length) as int;
    _tabs.insert(destination, tab);
    if (select || _selectedId == null) {
      _selectedId = tab.id;
    }
    notifyListeners();
  }
}
