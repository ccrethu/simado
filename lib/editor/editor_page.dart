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
import 'commands.dart';
import 'document.dart';
import 'editor_field.dart';
import 'editor_menu.dart';
import 'open_documents.dart';
import 'pane_bar.dart';
import 'preview.dart';
import 'recent_files.dart';
import 'status_bar.dart';
import 'tab_strip.dart';
import 'unsaved_dialog.dart';

/// What the window shows of the document.
enum ViewMode { edit, split, preview }

/// The window: a bar with the open documents as tabs and the menu button,
/// the text of one document and its preview side by side, and a line with
/// the document's state.
class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    required this.settings,
    required this.recent,
    this.initialPaths = const [],
  });

  final Settings settings;
  final RecentFiles recent;

  /// Files to open at the start.
  final List<String> initialPaths;

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final _documents = OpenDocuments();

  /// Keeps the text fields (cursor, undo steps) while only the preview
  /// is shown.
  final _editorsKey = GlobalKey();

  /// Takes the keys while no text field is shown.
  final _pageFocus = FocusNode();

  late final AppLifecycleListener _lifecycle;
  var _mode = ViewMode.split;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onExitRequested: _exitRequested);
    unawaited(_openPaths(widget.initialPaths));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _pageFocus.dispose();
    _documents.dispose();
    super.dispose();
  }

  // File commands

  List<XTypeGroup> _fileTypes(AppLocalizations l) => [
    XTypeGroup(
      label: l.fileTypeMarkdown,
      extensions: const ['md', 'markdown', 'txt'],
    ),
    XTypeGroup(label: l.fileTypeAll),
  ];

  Future<void> _open() async {
    final files = await openFiles(
      acceptedTypeGroups: _fileTypes(context.l10n),
      initialDirectory: _documents.active.folder,
    );
    await _openPaths([for (final file in files) file.path]);
  }

  /// Opens each of [paths] in a tab; what cannot be opened is reported
  /// and leaves the list of recent files.
  Future<void> _openPaths(List<String> paths) async {
    for (final path in paths) {
      final name = p.basename(path);
      try {
        final document = await _documents.open(path);
        widget.recent.add(document.path!);
      } on FileSystemException catch (e) {
        widget.recent.remove(path);
        final gone = !File(path).existsSync();
        _report(
          (l) => gone ? l.errorGone(name) : l.errorOpen(name, _reason(e)),
        );
      } on FormatException {
        _report((l) => l.errorNotText(name));
      }
    }
  }

  /// Saves [document] to its file, asking for one if it has none.
  /// Returns whether its text is stored now.
  Future<bool> _save(Document document) async {
    if (document.path == null) return _saveAs(document);
    return _write(document, null);
  }

  Future<bool> _saveAs(Document document) async {
    final l = context.l10n;
    final location = await getSaveLocation(
      acceptedTypeGroups: _fileTypes(l),
      initialDirectory: document.folder,
      suggestedName: document.name ?? l.defaultFileName,
    );
    if (location == null) return false;
    var path = location.path;
    // A name typed without an ending becomes a Markdown file.
    if (p.extension(path).isEmpty && !File('$path.md').existsSync()) {
      path = '$path.md';
    }
    return _write(document, path);
  }

  Future<bool> _write(Document document, String? path) async {
    try {
      await document.save(path);
      widget.recent.add(document.path!);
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

  // Closing, and changes that are not saved

  /// Whether [document] may be closed: it has no changes, or the user
  /// saved them or gave them up. The document is shown while asking.
  Future<bool> _mayDiscard(Document document) async {
    if (!document.modified) return true;
    _documents.activate(document);
    return switch (await askUnsaved(context, document.name)) {
      Unsaved.save => _save(document),
      Unsaved.discard => true,
      Unsaved.cancel => false,
    };
  }

  Future<void> _close(Document document) async {
    if (await _mayDiscard(document)) _documents.close(document);
  }

  /// Asks about every document with changes; one "Cancel" keeps the app.
  Future<AppExitResponse> _exitRequested() async {
    for (final document in _documents.modified) {
      if (!mounted || !await _mayDiscard(document)) {
        return AppExitResponse.cancel;
      }
    }
    return AppExitResponse.exit;
  }

  /// Ends the app the way closing the window does, so it asks first.
  Future<void> _quit() async {
    await ServicesBinding.instance.exitApplication(AppExitType.cancelable);
  }

  // Layout

  void _setMode(ViewMode mode) {
    setState(() => _mode = mode);
    if (mode == ViewMode.preview) _pageFocus.requestFocus();
  }

  /// All that the menu offers and the keys do, in the menu's order.
  List<List<Command>> _commands(AppLocalizations l) {
    final active = _documents.active;
    final recent = widget.recent;
    Command view(ViewMode mode, String label, LogicalKeyboardKey key) =>
        Command(
          label: label,
          shortcut: commandKey(key),
          selected: _mode == mode,
          run: () => _setMode(mode),
        );
    Command tab(String label, int steps) => Command(
      label: label,
      icon: steps > 0 ? Icons.arrow_forward : Icons.arrow_back,
      // Control on every system, as browsers and editors have it.
      shortcut: SingleActivator(
        LogicalKeyboardKey.tab,
        control: true,
        shift: steps < 0,
      ),
      enabled: _documents.all.length > 1,
      run: () => _documents.activateBy(steps),
    );
    return [
      [
        Command(
          label: l.menuNew,
          icon: Icons.note_add_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyN),
          run: _documents.addNew,
        ),
        Command(
          label: l.menuOpen,
          icon: Icons.folder_open_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyO),
          run: _open,
        ),
        Command.submenu(
          label: l.menuOpenRecent,
          icon: Icons.history,
          children: [
            if (recent.isEmpty)
              [Command(label: l.menuNoRecent, enabled: false, run: () {})],
            if (!recent.isEmpty) ...[
              [
                for (final path in recent.paths)
                  Command(
                    label: p.basename(path),
                    detail: p.dirname(path),
                    icon: Icons.description_outlined,
                    run: () => _openPaths([path]),
                  ),
              ],
              [
                Command(
                  label: l.menuClearRecent,
                  icon: Icons.delete_sweep_outlined,
                  run: recent.clear,
                ),
              ],
            ],
          ],
        ),
        Command(
          label: l.menuSave,
          icon: Icons.save_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyS),
          enabled: active.modified || active.path == null,
          run: () => _save(active),
        ),
        Command(
          label: l.menuSaveAs,
          icon: Icons.save_as_outlined,
          shortcut: commandKey(LogicalKeyboardKey.keyS, shift: true),
          run: () => _saveAs(active),
        ),
        Command(
          label: l.menuClose,
          icon: Icons.close,
          shortcut: commandKey(LogicalKeyboardKey.keyW),
          run: () => _close(active),
        ),
      ],
      [
        view(ViewMode.edit, l.menuViewEdit, LogicalKeyboardKey.digit1),
        view(ViewMode.split, l.menuViewSplit, LogicalKeyboardKey.digit2),
        view(ViewMode.preview, l.menuViewPreview, LogicalKeyboardKey.digit3),
      ],
      [tab(l.menuNextTab, 1), tab(l.menuPreviousTab, -1)],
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
      listenable: Listenable.merge([
        _documents,
        widget.recent,
        widget.settings,
      ]),
      builder: (context, _) {
        final commands = _commands(l);
        final tabsAtBottom =
            widget.settings.tabsPosition == TabsPosition.bottom;
        final active = _documents.active;
        final tabs = TabStrip(
          documents: _documents,
          onClose: _close,
          atBottom: tabsAtBottom,
        );
        final menu = EditorMenu(tooltip: l.menu, groups: commands);
        return CallbackShortcuts(
          bindings: shortcutsOf(commands),
          child: Scaffold(
            body: Focus(
              focusNode: _pageFocus,
              child: Column(
                children: [
                  // The menu button is always above the text: beside the
                  // tabs, or beside the document's name when they are below.
                  PaneBar(
                    trailing: menu,
                    child: tabsAtBottom
                        ? _BarTitle(active.name ?? l.untitled)
                        : tabs,
                  ),
                  const Divider(height: 1),
                  Expanded(child: _panes()),
                  if (tabsAtBottom) ...[
                    const Divider(height: 1),
                    PaneBar(child: tabs),
                  ],
                  const Divider(height: 1),
                  StatusBar(document: active),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _panes() {
    final active = _documents.active;
    final showEditor = _mode != ViewMode.preview;
    // One text field per document, the active one on top.
    final editors = IndexedStack(
      key: _editorsKey,
      index: _documents.activeIndex,
      sizing: StackFit.expand,
      children: [
        for (final document in _documents.all)
          EditorField(
            key: ObjectKey(document),
            document: document,
            active: showEditor && document == active,
          ),
      ],
    );
    final preview = LivePreview(document: active);
    return Row(
      children: [
        if (showEditor)
          Expanded(child: editors)
        else
          // Kept, not shown: in a size of its own, as the row gives none.
          Offstage(child: SizedBox(width: 400, height: 400, child: editors)),
        if (_mode == ViewMode.split) const VerticalDivider(width: 1),
        if (_mode != ViewMode.edit) Expanded(child: preview),
      ],
    );
  }
}

/// The name of the document being shown, in the bar above the text while
/// the tabs are below it.
class _BarTitle extends StatelessWidget {
  const _BarTitle(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
