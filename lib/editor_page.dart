import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'document.dart';
import 'preview.dart';

/// What the window shows of the document.
enum ViewMode { edit, split, preview }

enum _Unsaved { save, discard, cancel }

/// The window: a bar with the file commands, the text and its preview
/// side by side, and a line with the document's state.
class EditorPage extends StatefulWidget {
  const EditorPage({super.key, this.initialPath});

  /// A file to open at the start.
  final String? initialPath;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  static const _fileTypes = [
    XTypeGroup(label: 'Markdown', extensions: ['md', 'markdown', 'txt']),
    XTypeGroup(label: 'All files'),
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
      _report('Could not open ${p.basename(path)}: ${_reason(e)}');
    } on FormatException {
      _report('${p.basename(path)} is not a text file in UTF-8.');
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
      suggestedName: _document.name ?? 'Untitled.md',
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
      _report('Could not save: ${_reason(e)}');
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
    final answer = await showDialog<_Unsaved>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save the changes?'),
        content: Text(
          '${_document.name ?? 'This document'} has changes that are not '
          'saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _Unsaved.discard),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _Unsaved.cancel),
            child: const Text('Cancel'),
          ),
          FilledButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, _Unsaved.save),
            child: const Text('Save'),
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

  // Layout

  void _setMode(ViewMode mode) {
    setState(() => _mode = mode);
    if (mode != ViewMode.edit) _showPreviewNow();
    if (mode != ViewMode.preview) _editorFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Command on a Mac, Control elsewhere.
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    SingleActivator key(LogicalKeyboardKey key, {bool shift = false}) =>
        SingleActivator(key, control: !mac, meta: mac, shift: shift);

    return CallbackShortcuts(
      bindings: {
        key(LogicalKeyboardKey.keyN): _new,
        key(LogicalKeyboardKey.keyO): _open,
        key(LogicalKeyboardKey.keyS): _save,
        key(LogicalKeyboardKey.keyS, shift: true): _saveAs,
      },
      child: ListenableBuilder(
        listenable: _document,
        builder: (context, _) => Title(
          title:
              '${_document.modified ? '• ' : ''}'
              '${_document.name ?? 'Untitled'} – Simado',
          color: theme.colorScheme.primary,
          child: Scaffold(
            body: Focus(
              autofocus: true,
              child: Column(
                children: [
                  _toolbar(mac ? '⌘' : 'Ctrl+'),
                  const Divider(height: 1),
                  Expanded(child: _panes()),
                  const Divider(height: 1),
                  _StatusBar(document: _document),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolbar(String mod) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'New (${mod}N)',
            icon: const Icon(Icons.note_add_outlined),
            onPressed: _new,
          ),
          IconButton(
            tooltip: 'Open… (${mod}O)',
            icon: const Icon(Icons.folder_open_outlined),
            onPressed: _open,
          ),
          IconButton(
            tooltip: 'Save (${mod}S)',
            icon: const Icon(Icons.save_outlined),
            onPressed: _document.modified || _document.path == null
                ? _save
                : null,
          ),
          IconButton(
            tooltip: 'Save as… (${mod}Shift+S)',
            icon: const Icon(Icons.save_as_outlined),
            onPressed: _saveAs,
          ),
          const Spacer(),
          SegmentedButton<ViewMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ViewMode.edit,
                icon: Icon(Icons.edit_outlined),
                tooltip: 'Text only',
              ),
              ButtonSegment(
                value: ViewMode.split,
                icon: Icon(Icons.vertical_split_outlined),
                tooltip: 'Text and preview',
              ),
              ButtonSegment(
                value: ViewMode.preview,
                icon: Icon(Icons.visibility_outlined),
                tooltip: 'Preview only',
              ),
            ],
            selected: {_mode},
            onSelectionChanged: (selected) => _setMode(selected.single),
          ),
        ],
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
      decoration: const InputDecoration(
        border: InputBorder.none,
        contentPadding: EdgeInsets.all(16),
        hintText: 'Write Markdown here…',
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
    final theme = Theme.of(context);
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
                (document.path ?? 'Untitled') +
                    (document.modified ? ' (changed)' : ''),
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
                  'Line $line, column $column   '
                  '$words ${words == 1 ? 'word' : 'words'}',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
