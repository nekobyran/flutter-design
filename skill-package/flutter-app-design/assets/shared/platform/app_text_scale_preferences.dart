import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-owned text preference, stored independently of Windows display DPI.
///
/// Load before the native first frame. Slider previews are memory-only;
/// save on release, keyboard commit or reset through [save].
class AppTextScalePreferences extends ChangeNotifier {
  AppTextScalePreferences({
    this.storageKey = 'flutter_design.desktop_text_scale',
    SharedPreferencesAsync? preferences,
  }) : _injectedPreferences = preferences;

  static const double defaultScale = 1;
  static const double minScale = .8;
  static const double maxScale = 1.5;

  final String storageKey;
  final SharedPreferencesAsync? _injectedPreferences;
  late final SharedPreferencesAsync _preferences =
      _injectedPreferences ?? SharedPreferencesAsync();

  double _scale = defaultScale;
  double get scale => _scale;

  Future<void> load() async {
    preview(await _preferences.getDouble(storageKey) ?? defaultScale);
  }

  void preview(double value) {
    assert(value >= minScale && value <= maxScale);
    if (_scale == value) return;
    _scale = value;
    notifyListeners();
  }

  Future<void> save(double value) async {
    preview(value);
    await _preferences.setDouble(storageKey, value);
  }

  Future<void> reset() => save(defaultScale);
}
