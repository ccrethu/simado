import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

/// The Markdown file being edited: its text, where it is stored and
/// whether it has changes that are not saved.
///
/// In the editor lines end with "\n". A file that came with Windows line
/// ends ("\r\n") or a byte order mark is written back the same way.
class Document extends ChangeNotifier {
  Document() {
    text.addListener(_textChanged);
  }

  /// The text as the editor shows it.
  final TextEditingController text = TextEditingController();

  String? _path;
  String _saved = '';
  bool _modified = false;
  bool _crlf = false;
  bool _bom = false;

  /// The file's path, or null for a document that was never saved.
  String? get path => _path;

  /// The file's name, or null for a document that was never saved.
  String? get name => _path == null ? null : p.basename(_path!);

  /// The folder of the file, where its pictures are looked for.
  String? get folder => _path == null ? null : p.dirname(_path!);

  /// Whether the text differs from what is stored.
  bool get modified => _modified;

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
    _crlf = false;
    _bom = false;
    _set('');
  }

  /// Reads the file at [path]. Throws a [FileSystemException] when it
  /// cannot be read and a [FormatException] when it is not UTF-8 text.
  Future<void> load(String path) async {
    final bytes = await File(path).readAsBytes();
    // The decoder drops a byte order mark, so it is looked for here.
    final content = utf8.decode(bytes);
    _bom =
        bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF;
    _crlf = content.contains('\r\n');
    _path = p.absolute(path);
    _set(content.replaceAll('\r\n', '\n'));
  }

  /// Writes the text to [path], or to the document's own file.
  Future<void> save([String? path]) async {
    final target = path ?? _path;
    if (target == null) throw StateError('No file to save to.');
    final content = text.text;
    var out = _crlf ? content.replaceAll('\n', '\r\n') : content;
    if (_bom) out = '\uFEFF$out';
    await File(target).writeAsString(out, flush: true);
    _path = p.absolute(target);
    _saved = content;
    _modified = text.text != _saved;
    notifyListeners();
  }

  void _set(String content) {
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
