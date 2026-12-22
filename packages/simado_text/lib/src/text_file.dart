import 'dart:convert';

/// How a text file was written, beyond its text: kept so that saving
/// gives the file back the way it came.
class TextFormat {
  const TextFormat({this.crlf = false, this.bom = false});

  /// Lines end with "\r\n" (Windows) and not with "\n".
  final bool crlf;

  /// The file starts with a byte order mark.
  final bool bom;

  @override
  bool operator ==(Object other) =>
      other is TextFormat && other.crlf == crlf && other.bom == bom;

  @override
  int get hashCode => Object.hash(crlf, bom);

  @override
  String toString() => 'TextFormat(crlf: $crlf, bom: $bom)';
}

/// The content of a text file: its text with lines ending in "\n", and
/// the [format] it had.
class TextFile {
  const TextFile(this.text, [this.format = const TextFormat()]);

  /// Reads the [bytes] of a file in UTF-8. Throws a [FormatException]
  /// when they are not UTF-8 text.
  factory TextFile.decode(List<int> bytes) {
    // The decoder drops a byte order mark, so it is looked for here.
    final content = utf8.decode(bytes);
    final bom =
        bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF;
    return TextFile(
      content.replaceAll('\r\n', '\n'),
      TextFormat(crlf: content.contains('\r\n'), bom: bom),
    );
  }

  final String text;
  final TextFormat format;

  /// The bytes to write: the text in UTF-8 with the line ends and the
  /// byte order mark of [format].
  List<int> encode() {
    final content = format.crlf ? text.replaceAll('\n', '\r\n') : text;
    return [
      if (format.bom) ...const [0xEF, 0xBB, 0xBF],
      ...utf8.encode(content),
    ];
  }
}
