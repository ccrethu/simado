import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:simado_text/simado_text.dart';

/// The Markdown file being edited: its text, where it is stored and
/// whether it has changes that are not saved.
///
/// In the editor lines end with "\n". A file that came with Windows line
/// ends or a byte order mark is written back the same way ([TextFormat]).
class Document extends ChangeNotifier {
  Document() {
    text.addListener(_textChanged);
  }

  /// The text as the editor shows it.
  final TextEditingController text = TextEditingController();

  String? _path;
  String _saved = '';
  bool _modified = false;
  TextFormat _format = const TextFormat();

  /// The file's path, or null for a document that was never saved.
  String? get path => _path;

  /// The file's name, or null for a document that was never saved.
  String? get name => _path == null ? null : p.basename(_path!);

  /// The folder of the file, where its pictures are looked for.
  String? get folder => _path == null ? null : p.dirname(_path!);

  /// Whether the text differs from what is stored.
  bool get modified => _modified;

  /// Whether nothing was done with it yet: no file, no text. Opening a
  /// file may take its place.
  bool get isBlank => _path == null && !_modified && text.text.isEmpty;

  void _textChanged() {
    final now = text.text != _saved;
    if (now != _modified) {
      _modified = now;
      notifyListeners();
    }
  }

  /// Starts an empty document.
  void clear() {
    _path = null;
    _format = const TextFormat();
    _show('');
  }

  /// Reads the file at [path]. Throws a [FileSystemException] when it
  /// cannot be read and a [FormatException] when it is not UTF-8 text;
  /// the document then stays as it was.
  Future<void> load(String path) async {
    final file = TextFile.decode(await File(path).readAsBytes());
    _path = p.absolute(path);
    _format = file.format;
    _show(file.text);
  }

  /// Writes the text to [path], or to the document's own file.
  Future<void> save([String? path]) async {
    final target = path ?? _path;
    if (target == null) throw StateError('No file to save to.');
    final content = text.text;
    await File(target)
        .writeAsBytes(TextFile(content, _format).encode(), flush: true);
    _path = p.absolute(target);
    _saved = content;
    _modified = text.text != _saved;
    notifyListeners();
  }

  /// Puts [content] into the editor as the stored state.
  void _show(String content) {
    _saved = content;
    text.value = TextEditingValue(
      text: content,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _modified = false;
    notifyListeners();
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }
}
