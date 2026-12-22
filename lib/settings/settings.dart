import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../print/paper.dart';
import '../theme/themes.dart';
import 'text_look.dart';

/// The languages the app has texts for, with their own names.
const languages = <String, String>{'en': 'English', 'de': 'Deutsch'};

/// What the user chose in the settings: light or dark, the theme, the
/// language and how the texts are set. Each change is stored at once and kept for the next start.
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
    _editorText = _readLook(store, _editorKey, TextLook.editor);
    _previewText = _readLook(store, _previewKey, TextLook.preview);
    _paper = Paper.values.asNameMap()[store.getString(_paperKey)];
    _pageFooter = store.getBool(_footerKey) ?? true;
  }

  static const _modeKey = 'themeMode';
  static const _themeKey = 'theme';
  static const _languageKey = 'language';
  static const _editorKey = 'editor';
  static const _previewKey = 'preview';
  static const _paperKey = 'paper';
  static const _footerKey = 'pageFooter';

  final SharedPreferences? _store;

  var _themeMode = ThemeMode.system;
  var _preset = themePresets.first;
  String? _language;
  var _editorText = TextLook.editor;
  var _previewText = TextLook.preview;
  Paper? _paper;
  var _pageFooter = true;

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

  /// How the text to write in is set.
  TextLook get editorText => _editorText;
  set editorText(TextLook value) {
    if (value == _editorText) return;
    _editorText = value;
    _writeLook(_editorKey, value);
    notifyListeners();
  }

  /// How the formatted page is set.
  TextLook get previewText => _previewText;
  set previewText(TextLook value) {
    if (value == _previewText) return;
    _previewText = value;
    _writeLook(_previewKey, value);
    notifyListeners();
  }

  /// The paper of a PDF file, or null as long as none was chosen: then
  /// it is the one usual where the user lives.
  Paper? get paper => _paper;
  set paper(Paper? value) {
    if (value == _paper) return;
    _paper = value;
    if (value == null) {
      _store?.remove(_paperKey);
    } else {
      _store?.setString(_paperKey, value.name);
    }
    notifyListeners();
  }

  /// Whether printed pages have the file's name and their number at
  /// the foot.
  bool get pageFooter => _pageFooter;
  set pageFooter(bool value) {
    if (value == _pageFooter) return;
    _pageFooter = value;
    _store?.setBool(_footerKey, value);
    notifyListeners();
  }

  /// The look stored under [prefix]; what is missing or out of range
  /// comes from [fallback] or is brought into range.
  static TextLook _readLook(
    SharedPreferences store,
    String prefix,
    TextLook fallback,
  ) => fallback.copyWith(
    font: FontKind.values.asNameMap()[store.getString('${prefix}Font')],
    fontName: store.getString('${prefix}FontName'),
    size: store.getDouble('${prefix}Size'),
    lineHeight: store.getDouble('${prefix}LineHeight'),
    blockSpacing: store.getDouble('${prefix}BlockSpacing'),
  );

  void _writeLook(String prefix, TextLook look) {
    _store
      ?..setString('${prefix}Font', look.font.name)
      ..setString('${prefix}FontName', look.fontName)
      ..setDouble('${prefix}Size', look.size)
      ..setDouble('${prefix}LineHeight', look.lineHeight)
      ..setDouble('${prefix}BlockSpacing', look.blockSpacing);
  }
}
