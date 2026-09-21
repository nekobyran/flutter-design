import 'package:flutter/foundation.dart';

import 'fd_workspace_tab.dart';

class FdTabController extends ChangeNotifier {
  FdTabController({
    Iterable<FdWorkspaceTab> tabs = const <FdWorkspaceTab>[],
    String? selectedId,
  })  : _tabs = List<FdWorkspaceTab>.of(tabs),
        _selectedId = selectedId {
    final ids = <String>{};
    for (final tab in _tabs) {
      if (!ids.add(tab.id)) {
        throw ArgumentError.value(
          tab.id,
          'tabs',
          'Initial tab ids must be unique.',
        );
      }
    }
    if (_selectedId != null && !ids.contains(_selectedId)) {
      throw ArgumentError.value(
        _selectedId,
        'selectedId',
        'selectedId must refer to an initial tab.',
      );
    }
    if (_tabs.isNotEmpty && _selectedId == null) {
      _selectedId = _tabs.first.id;
    }
  }

  final List<FdWorkspaceTab> _tabs;
  final Set<String> _reservedIds = <String>{};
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

  bool containsId(String id) => _tabs.any((tab) => tab.id == id);

  bool isIdReserved(String id) => _reservedIds.contains(id);

  int indexOfExact(FdWorkspaceTab tab) =>
      _tabs.indexWhere((candidate) => identical(candidate, tab));

  bool reserveId(String id) {
    if (containsId(id) || _reservedIds.contains(id)) return false;
    _reservedIds.add(id);
    return true;
  }

  void releaseIdReservation(String id) {
    _reservedIds.remove(id);
  }

  void add(FdWorkspaceTab tab, {bool select = true}) {
    if (_reservedIds.contains(tab.id) || containsId(tab.id)) {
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
    if (!containsId(id)) return;
    _selectedId = id;
    notifyListeners();
  }

  /// Moves [id] to an insertion slot in the range 0..tabs.length.
  void reorder(String id, int insertionIndex) {
    final from = _tabs.indexWhere((tab) => tab.id == id);
    if (from < 0 || _tabs.isEmpty) return;
    var slot = insertionIndex.clamp(0, _tabs.length) as int;
    final tab = _tabs.removeAt(from);
    if (slot > from) slot -= 1;
    slot = slot.clamp(0, _tabs.length) as int;
    _tabs.insert(slot, tab);
    notifyListeners();
  }

  FdWorkspaceTab? remove(String id) {
    final index = _tabs.indexWhere((tab) => tab.id == id);
    if (index < 0) return null;
    return _removeAt(index);
  }

  FdWorkspaceTab? removeExact(FdWorkspaceTab tab) {
    final index = indexOfExact(tab);
    if (index < 0) return null;
    return _removeAt(index);
  }

  /// Removes [tab] and reserves its id before listeners observe the removal.
  ///
  /// This closes the synchronous reentrancy gap between ownership removal and
  /// id reservation during a cross-view transfer.
  FdWorkspaceTab? removeExactAndReserve(FdWorkspaceTab tab) {
    final index = indexOfExact(tab);
    if (index < 0 || _reservedIds.contains(tab.id)) return null;
    _reservedIds.add(tab.id);
    return _removeAt(index);
  }

  FdWorkspaceTab _removeAt(int index) {
    final removed = _tabs.removeAt(index);
    if (_selectedId == removed.id) {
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

  bool restore(
    FdWorkspaceTab tab, {
    int? index,
    bool select = true,
    bool consumeReservation = false,
  }) {
    final reserved = _reservedIds.contains(tab.id);
    if (containsId(tab.id)) return false;
    if (reserved && !consumeReservation) return false;
    if (consumeReservation && !reserved) return false;

    final destination = (index ?? _tabs.length).clamp(0, _tabs.length) as int;
    _tabs.insert(destination, tab);
    if (consumeReservation) {
      _reservedIds.remove(tab.id);
    }
    if (select || _selectedId == null) {
      _selectedId = tab.id;
    }
    notifyListeners();
    return true;
  }
}
