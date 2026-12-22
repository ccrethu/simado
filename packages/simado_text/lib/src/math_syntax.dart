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
