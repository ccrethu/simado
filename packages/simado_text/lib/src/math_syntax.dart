import 'package:markdown/markdown.dart' as md;

/// Formulas inside a line of Markdown, written the way LaTeX and pandoc
/// have them:
///
///     $a^2 + b^2$      in the line
///     \(a^2 + b^2\)    the same
///     $$E = mc^2$$     set off, larger
///     \[E = mc^2\]     the same
///
/// A dollar sign that stands for money is left alone: a formula does not
/// start or end with a space, and no digit follows its end ("$5 and $10").
/// `\$` is a plain dollar sign.
///
/// A formula becomes an element with the tag [tag], its LaTeX source as
/// text and the attribute [styleAttribute] set to "text" or "display".
class MathInlineSyntax extends md.InlineSyntax {
  MathInlineSyntax() : super(_pattern);

  static const tag = 'latex';
  static const styleAttribute = 'MathStyle';

  /// What may stand inside: anything but a line end, a backslash only
  /// with the character it escapes.
  static const _inside = r'(?:\\.|[^\\\n])';

  static const _pattern =
      // $$…$$
      r'\$\$('
      '$_inside'
      r'+?)\$\$'
      // \[…\]
      r'|\\\[('
      '$_inside'
      r'+?)\\\]'
      // \(…\)
      r'|\\\(('
      '$_inside'
      r'+?)\\\)'
      // $…$, tight at both ends and without a dollar sign inside
      r'|\$(?!\s)((?:\\.|[^\\\n$])+?)(?<!\s)\$(?!\d)';

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final display = match[1] ?? match[2];
    final source = display ?? match[3] ?? match[4]!;
    parser.addNode(
      md.Element.text(tag, source.trim())
        ..attributes[styleAttribute] = display != null ? 'display' : 'text',
    );
    return true;
  }
}

/// A formula that stands on its own, set off from the text:
///
///     $$                      \[
///     E = mc^2        or      E = mc^2
///     $$                      \]
///
/// or all on one line (`$$E = mc^2$$`, `\[E = mc^2\]`) with nothing else
/// on it. Empty lines inside belong to the formula. A block that is not
/// closed reaches to the end of the text, as a code block does.
///
/// It becomes an element with the tag [tag] and its LaTeX source as text.
class MathBlockSyntax extends md.BlockSyntax {
  const MathBlockSyntax();

  static const tag = 'mathblock';

  static final _dollarLine = RegExp(r'^ {0,3}\$\$(.+)\$\$\s*$');
  static final _bracketLine = RegExp(r'^ {0,3}\\\[(.+)\\\]\s*$');
  static final _dollarFence = RegExp(r'^ {0,3}\$\$\s*$');
  static final _bracketOpen = RegExp(r'^ {0,3}\\\[\s*$');
  static final _bracketClose = RegExp(r'^ {0,3}\\\]\s*$');

  @override
  RegExp get pattern => RegExp(r'^ {0,3}(?:\$\$|\\\[)');

  @override
  bool canParse(md.BlockParser parser) {
    final line = parser.current.content;
    return _dollarFence.hasMatch(line) ||
        _bracketOpen.hasMatch(line) ||
        _dollarLine.hasMatch(line) ||
        _bracketLine.hasMatch(line);
  }

  @override
  md.Node parse(md.BlockParser parser) {
    final first = parser.current.content;
    final oneLine =
        _dollarLine.firstMatch(first) ?? _bracketLine.firstMatch(first);
    parser.advance();
    if (oneLine != null) return _formula(oneLine[1]!);

    final close = _dollarFence.hasMatch(first) ? _dollarFence : _bracketClose;
    final lines = <String>[];
    while (!parser.isDone) {
      final line = parser.current.content;
      parser.advance();
      if (close.hasMatch(line)) break;
      lines.add(line);
    }
    return _formula(lines.join('\n'));
  }

  static md.Element _formula(String source) =>
      md.Element.text(tag, source.trim());
}
