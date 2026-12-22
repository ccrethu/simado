import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'document.dart';
import 'l10n/app_localizations.dart';
import 'preview.dart';
import 'settings.dart';
import 'settings_dialog.dart';

/// What the window shows of the document.
enum ViewMode { edit, split, preview }

enum _Unsaved { save, discard, cancel }

/// The window: the text and its preview side by side, a menu that floats
/// above them in the corner, and a line with the document's state.
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.settings, this.initialPath});

  final Settings settings;

  /// A file to open at the start.
  final String? initialPath;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  AppLocalizations get _l => AppLocalizations.of(context);

  List<XTypeGroup> get _fileTypes => [
    XTypeGroup(
      label: _l.fileTypeMarkdown,
      extensions: const ['md', 'markdown', 'txt'],
    ),
    XTypeGroup(label: _l.fileTypeAll),
  ];

  final _document = Document();
  final _editorFocus = FocusNode();

  /// The text the preview shows: the editor's, a moment after the last
  /// key, so that typing is not held up by formatting the page.
  final _previewText = ValueNotifier<String>('');
  Timer? _previewTimer;

  late final AppLifecycleListener _lifecycle;
  var _mode = ViewMode.split;

  @override
  void initState() {
    super.initState();
    _document.text.addListener(_schedulePreview);
    _lifecycle = AppLifecycleListener(onExitRequested: _exitRequested);
    final path = widget.initialPath;
    if (path != null) unawaited(_load(path));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _previewTimer?.cancel();
    _previewText.dispose();
    _editorFocus.dispose();
    _document.dispose();
    super.dispose();
  }

  void _schedulePreview() {
    if (_document.text.text == _previewText.value) return;
    _previewTimer?.cancel();
    _previewTimer = Timer(const Duration(milliseconds: 200), () {
      _previewText.value = _document.text.text;
    });
  }

  void _showPreviewNow() {
    _previewTimer?.cancel();
    _previewText.value = _document.text.text;
  }

  // File commands

  /// New and Close do the same while the window holds one document: they
  /// leave it empty.
  Future<void> _new() async {
    if (!await _mayDiscard()) return;
    _document.clear();
    _showPreviewNow();
    _editorFocus.requestFocus();
  }

  Future<void> _open() async {
    if (!await _mayDiscard()) return;
    final file = await openFile(
      acceptedTypeGroups: _fileTypes,
      initialDirectory: _document.folder,
    );
    if (file == null) return;
    await _load(file.path);
  }

  Future<void> _load(String path) async {
    try {
      await _document.load(path);
      _showPreviewNow();
    } on FileSystemException catch (e) {
      _report(_l.errorOpen(p.basename(path), _reason(e)));
    } on FormatException {
      _report(_l.errorNotText(p.basename(path)));
    }
  }

  /// Saves to the document's file, asking for one if it has none.
  /// Returns whether the text is stored now.
  Future<bool> _save() async {
    if (_document.path == null) return _saveAs();
    return _write(null);
  }

  Future<bool> _saveAs() async {
    final location = await getSaveLocation(
      acceptedTypeGroups: _fileTypes,
      initialDirectory: _document.folder,
      suggestedName: _document.name ?? _l.defaultFileName,
    );
    if (location == null) return false;
    var path = location.path;
    // A name typed without an ending becomes a Markdown file.
    if (p.extension(path).isEmpty && !File('$path.md').existsSync()) {
      path = '$path.md';
    }
    return _write(path);
  }

  Future<bool> _write(String? path) async {
    try {
      await _document.save(path);
      return true;
    } on FileSystemException catch (e) {
      _report(_l.errorSave(_reason(e)));
      return false;
    }
  }

  static String _reason(FileSystemException e) =>
      e.osError?.message ?? e.message;

  void _report(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // Changes that are not saved

  /// Whether the document may be replaced or closed: it has no changes,
  /// or the user saved them or gave them up.
  Future<bool> _mayDiscard() async {
    if (!_document.modified) return true;
    final l = _l;
    final name = _document.name;
    final answer = await showDialog<_Unsaved>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.unsavedTitle),
        content: Text(
          name == null ? l.unsavedBodyUntitled : l.unsavedBody(name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _Unsaved.discard),
            child: Text(l.discard),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _Unsaved.cancel),
            child: Text(l.cancel),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, _Unsaved.save),
            child: Text(l.save),
          ),
        ],
      ),
    );
    return switch (answer) {
      _Unsaved.save => _save(),
      _Unsaved.discard => true,
      _Unsaved.cancel || null => false,
    };
  }

  Future<AppExitResponse> _exitRequested() async {
    return await _mayDiscard() ? AppExitResponse.exit : AppExitResponse.cancel;
  }

  /// Ends the app the way closing the window does, so it asks first.
  Future<void> _quit() async {
    await ServicesBinding.instance.exitApplication(AppExitType.cancelable);
  }

  Future<void> _settings() => showSettingsDialog(context, widget.settings);

  // Layout

  void _setMode(ViewMode mode) {
    setState(() => _mode = mode);
    if (mode != ViewMode.edit) _showPreviewNow();
    if (mode != ViewMode.preview) _editorFocus.requestFocus();
  }

  /// A key with Command on a Mac and Control elsewhere.
  static SingleActivator _key(LogicalKeyboardKey key, {bool shift = false}) {
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return SingleActivator(key, control: !mac, meta: mac, shift: shift);
  }

  static final _keyNew = _key(LogicalKeyboardKey.keyN);
  static final _keyOpen = _key(LogicalKeyboardKey.keyO);
  static final _keySave = _key(LogicalKeyboardKey.keyS);
  static final _keySaveAs = _key(LogicalKeyboardKey.keyS, shift: true);
  static final _keyClose = _key(LogicalKeyboardKey.keyW);
  static final _keySettings = _key(LogicalKeyboardKey.comma);
  static final _keyQuit = _key(LogicalKeyboardKey.keyQ);
  static final _keyView = {
    ViewMode.edit: _key(LogicalKeyboardKey.digit1),
    ViewMode.split: _key(LogicalKeyboardKey.digit2),
    ViewMode.preview: _key(LogicalKeyboardKey.digit3),
  };

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        _keyNew: _new,
        _keyOpen: _open,
        _keySave: _save,
        _keySaveAs: _saveAs,
        _keyClose: _new,
        _keySettings: _settings,
        _keyQuit: _quit,
        for (final MapEntry(:key, :value) in _keyView.entries)
          value: () => _setMode(key),
      },
      child: ListenableBuilder(
        listenable: _document,
        builder: (context, _) => Scaffold(
          body: Focus(
            autofocus: true,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(child: _panes()),
                      PositionedDirectional(top: 8, end: 8, child: _menu()),
                    ],
                  ),
                ),
                const Divider(height: 1),
                _StatusBar(document: _document),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The button in the corner and the menu it opens.
  Widget _menu() {
    final l = _l;
    MenuItemButton item(
      IconData icon,
      String label,
      MenuSerializableShortcut key,
      VoidCallback? onPressed,
    ) => MenuItemButton(
      leadingIcon: Icon(icon),
      shortcut: key,
      onPressed: onPressed,
      child: Text(label),
    );
    RadioMenuButton<ViewMode> view(ViewMode mode, String label) =>
        RadioMenuButton<ViewMode>(
          value: mode,
          groupValue: _mode,
          shortcut: _keyView[mode],
          onChanged: (mode) => _setMode(mode!),
          child: Text(label),
        );
    return MenuAnchor(
      alignmentOffset: const Offset(0, 4),
      menuChildren: [
        item(Icons.note_add_outlined, l.menuNew, _keyNew, _new),
        item(Icons.folder_open_outlined, l.menuOpen, _keyOpen, _open),
        item(
          Icons.save_outlined,
          l.menuSave,
          _keySave,
          _document.modified || _document.path == null ? _save : null,
        ),
        item(Icons.save_as_outlined, l.menuSaveAs, _keySaveAs, _saveAs),
        item(Icons.close, l.menuClose, _keyClose, _new),
        const Divider(),
        view(ViewMode.edit, l.menuViewEdit),
        view(ViewMode.split, l.menuViewSplit),
        view(ViewMode.preview, l.menuViewPreview),
        const Divider(),
        item(Icons.tune, l.menuSettings, _keySettings, _settings),
        item(Icons.logout, l.menuQuit, _keyQuit, _quit),
      ],
      builder: (context, controller, _) => IconButton.filledTonal(
        tooltip: l.menu,
        icon: const Icon(Icons.menu),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }

  Widget _panes() {
    final editor = TextField(
      key: const Key('editor'),
      controller: _document.text,
      focusNode: _editorFocus,
      autofocus: true,
      expands: true,
      maxLines: null,
      textAlignVertical: TextAlignVertical.top,
      keyboardType: TextInputType.multiline,
      style: const TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: monospaceFonts,
        fontSize: 14,
        height: 1.4,
      ),
      decoration: InputDecoration(
        border: InputBorder.none,
        contentPadding: const EdgeInsets.all(16),
        hintText: _l.editorHint,
      ),
    );
    final preview = ValueListenableBuilder<String>(
      valueListenable: _previewText,
      builder: (context, text, _) =>
          Preview(text: text, folder: _document.folder),
    );
    return switch (_mode) {
      ViewMode.edit => editor,
      ViewMode.preview => preview,
      ViewMode.split => Row(
        children: [
          Expanded(child: editor),
          const VerticalDivider(width: 1),
          Expanded(child: preview),
        ],
      ),
    };
  }
}

/// The line at the bottom: the file, whether it has changes, where the
/// cursor is and how many words the text has.
class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.document});

  final Document document;

  /// Anything between spaces that has a letter or a digit in it.
  static final _word = RegExp(r'\S*[\p{L}\p{N}]\S*', unicode: true);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = document.path ?? l.untitled;
    final style = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return DefaultTextStyle(
      style: style,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                document.modified ? l.changedMark(name) : name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: document.text,
              builder: (context, value, _) {
                final text = value.text;
                final offset = value.selection.isValid
                    ? value.selection.extentOffset.clamp(0, text.length)
                    : 0;
                final before = text.substring(0, offset);
                final line = '\n'.allMatches(before).length + 1;
                final column = offset - (before.lastIndexOf('\n') + 1) + 1;
                final words = _word.allMatches(text).length;
                return Text(
                  '${l.statusPosition(line, column)}   '
                  '${l.statusWords(words)}',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
