import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../l10n/app_localizations.dart';
import '../settings/settings.dart';
import '../settings/settings_dialog.dart';
import '../texts/l10n_context.dart';
import '../theme/monospace.dart';
import 'commands.dart';
import 'document.dart';
import 'editor_menu.dart';
import 'preview.dart';
import 'status_bar.dart';
import 'unsaved_dialog.dart';

/// What the window shows of the document.
enum ViewMode { edit, split, preview }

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
    _previewTimer = Timer(const Duration(milliseconds: 200), _showPreviewNow);
  }

  void _showPreviewNow() {
    _previewTimer?.cancel();
    _previewText.value = _document.text.text;
  }

  // File commands

  List<XTypeGroup> _fileTypes(AppLocalizations l) => [
    XTypeGroup(
      label: l.fileTypeMarkdown,
      extensions: const ['md', 'markdown', 'txt'],
    ),
    XTypeGroup(label: l.fileTypeAll),
  ];

  /// Leaves the window with an empty document. "New" and "Close" are both
  /// this while the window holds one document.
  Future<void> _new() async {
    if (!await _mayDiscard()) return;
    _document.clear();
    _showPreviewNow();
    _editorFocus.requestFocus();
  }

  Future<void> _open() async {
    if (!await _mayDiscard() || !mounted) return;
    final file = await openFile(
      acceptedTypeGroups: _fileTypes(context.l10n),
      initialDirectory: _document.folder,
    );
    if (file != null) await _load(file.path);
  }

  Future<void> _load(String path) async {
    try {
      await _document.load(path);
      _showPreviewNow();
    } on FileSystemException catch (e) {
      _report((l) => l.errorOpen(p.basename(path), _reason(e)));
    } on FormatException {
      _report((l) => l.errorNotText(p.basename(path)));
    }
  }

  /// Saves to the document's file, asking for one if it has none.
  /// Returns whether the text is stored now.
  Future<bool> _save() async {
    if (_document.path == null) return _saveAs();
    return _write(null);
  }

  Future<bool> _saveAs() async {
    final l = context.l10n;
    final location = await getSaveLocation(
      acceptedTypeGroups: _fileTypes(l),
      initialDirectory: _document.folder,
      suggestedName: _document.name ?? l.defaultFileName,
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
      _report((l) => l.errorSave(_reason(e)));
      return false;
    }
  }

  static String _reason(FileSystemException e) =>
      e.osError?.message ?? e.message;

  void _report(String Function(AppLocalizations l) message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message(context.l10n))));
  }

  // Changes that are not saved

  /// Whether the document may be replaced or closed: it has no changes,
  /// or the user saved them or gave them up.
  Future<bool> _mayDiscard() async {
    if (!_document.modified) return true;
    return switch (await askUnsaved(context, _document.name)) {
      Unsaved.save => _save(),
      Unsaved.discard => true,
      Unsaved.cancel => false,
    };
  }

  Future<AppExitResponse> _exitRequested() async {
    return await _mayDiscard() ? AppExitResponse.exit : AppExitResponse.cancel;
  }

  /// Ends the app the way closing the window does, so it asks first.
  Future<void> _quit() async {
    await ServicesBinding.instance.exitApplication(AppExitType.cancelable);
  }

  // Layout

  void _setMode(ViewMode mode) {
    setState(() => _mode = mode);
    if (mode != ViewMode.edit) _showPreviewNow();
    if (mode != ViewMode.preview) _editorFocus.requestFocus();
  }

  /// All that the menu offers and the keys do, in the menu's order.
  List<List<Command>> _commands(AppLocalizations l) {
    Command view(ViewMode mode, String label, LogicalKeyboardKey key) =>
        Command(
          label: label,
          shortcut: commandKey(key),
          selected: _mode == mode,
          run: () => _setMode(mode),
        );
    return [
      [
        Command(
          label: l.menuNew,
          icon: Icons.note_add_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyN),
          run: _new,
        ),
        Command(
          label: l.menuOpen,
          icon: Icons.folder_open_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyO),
          run: _open,
        ),
        Command(
          label: l.menuSave,
          icon: Icons.save_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyS),
          enabled: _document.modified || _document.path == null,
          run: _save,
        ),
        Command(
          label: l.menuSaveAs,
          icon: Icons.save_as_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyS, shift: true),
          run: _saveAs,
        ),
        Command(
          label: l.menuClose,
          icon: Icons.close,
          shortcut: commandKey(LogicalKeyboardKey.keyW),
          run: _new,
        ),
      ],
      [
        view(ViewMode.edit, l.menuViewEdit, LogicalKeyboardKey.digit1),
        view(ViewMode.split, l.menuViewSplit, LogicalKeyboardKey.digit2),
        view(ViewMode.preview, l.menuViewPreview, LogicalKeyboardKey.digit3),
      ],
      [
        Command(
          label: l.menuSettings,
          icon: Icons.tune,
          shortcut: commandKey(LogicalKeyboardKey.comma),
          run: () => showSettingsDialog(context, widget.settings),
        ),
        Command(
          label: l.menuQuit,
          icon: Icons.logout,
          shortcut: commandKey(LogicalKeyboardKey.keyQ),
          run: _quit,
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: _document,
      builder: (context, _) {
        final commands = _commands(l);
        return CallbackShortcuts(
          bindings: shortcutsOf(commands),
          child: Scaffold(
            body: Focus(
              autofocus: true,
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(child: _panes(l)),
                        PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: EditorMenu(tooltip: l.menu, groups: commands),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  StatusBar(document: _document),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _panes(AppLocalizations l) {
    final editor = TextField(
      key: const Key('editor'),
      controller: _document.text,
      focusNode: _editorFocus,
      autofocus: true,
      expands: true,
      maxLines: null,
      textAlignVertical: TextAlignVertical.top,
      keyboardType: TextInputType.multiline,
      style: monospace.copyWith(fontSize: 14, height: 1.4),
      decoration: InputDecoration(
        border: InputBorder.none,
        contentPadding: const EdgeInsets.all(16),
        hintText: l.editorHint,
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
