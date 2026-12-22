import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/themes.dart';

/// The languages the app has texts for, with their own names.
const languages = <String, String>{'en': 'English', 'de': 'Deutsch'};

/// What the user chose in the settings: light or dark, the theme and the
/// language. Each change is stored at once and kept for the next start.
class Settings extends ChangeNotifier {
  /// Settings with [store] to keep them in; without one they last as long
  /// as the app runs.
  Settings([this._store]) {
    final store = _store;
    if (store == null) return;
    _themeMode =
        ThemeMode.values.asNameMap()[store.getString(_modeKey)] ??
        ThemeMode.system;
    _preset = presetById(store.getString(_themeKey));
    final language = store.getString(_languageKey);
    _language = languages.containsKey(language) ? language : null;
  }

  /// The settings stored on this computer.
  static Future<Settings> load() async {
    try {
      return Settings(await SharedPreferences.getInstance());
    } on Exception {
      // Nowhere to store them: the app works with the defaults.
      return Settings();
    }
  }

  static const _modeKey = 'themeMode';
  static const _themeKey = 'theme';
  static const _languageKey = 'language';

  final SharedPreferences? _store;

  var _themeMode = ThemeMode.system;
  var _preset = themePresets.first;
  String? _language;

  /// Light, dark, or as the system is set.
  ThemeMode get themeMode => _themeMode;
  set themeMode(ThemeMode value) {
    if (value == _themeMode) return;
    _themeMode = value;
    _store?.setString(_modeKey, value.name);
    notifyListeners();
  }

  /// The colours.
  ThemePreset get preset => _preset;
  set preset(ThemePreset value) {
    if (value.id == _preset.id) return;
    _preset = value;
    _store?.setString(_themeKey, value.id);
    notifyListeners();
  }

  /// The language's code ("en", "de"), or null for the system's language.
  String? get language => _language;
  set language(String? value) {
    if (value == _language) return;
    _language = value;
    if (value == null) {
      _store?.remove(_languageKey);
    } else {
      _store?.setString(_languageKey, value);
    }
    notifyListeners();
  }
}
