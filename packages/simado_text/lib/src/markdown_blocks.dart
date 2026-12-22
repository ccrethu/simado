import 'package:markdown/markdown.dart' as md;

/// One block of a Markdown text as it stands at the top level: a heading,
/// a paragraph, a whole list, a table, a code block.
class MarkdownBlock {
  const MarkdownBlock(this.startLine, this.text);

  /// The line of the text the block starts on, counted from 0.
  final int startLine;

  /// The block's own lines.
  final String text;

  @override
  bool operator ==(Object other) =>
      other is MarkdownBlock &&
      other.startLine == startLine &&
      other.text == text;

  @override
  int get hashCode => Object.hash(startLine, text);

  @override
  String toString() => 'MarkdownBlock($startLine, ${text.length} chars)';
}

/// A Markdown text cut into its top-level blocks, so that each can be
/// shown on its own and found again by its line.
class MarkdownBlocks {
  const MarkdownBlocks(this.blocks, this.definitions, this.lineCount);

  /// Cuts [source] the way the Markdown parser itself sees it (GitHub
  /// flavour): what belongs together there is one block here. Further
  /// kinds of blocks the text is shown with (formulas) are given as
  /// [blockSyntaxes], so that they are cut the same way.
  factory MarkdownBlocks.split(
    String source, {
    Iterable<md.BlockSyntax> blockSyntaxes = const [],
  }) {
    final texts = source.split('\n');
    final lines = [for (final text in texts) md.Line(text)];
    final document = md.Document(
      blockSyntaxes: blockSyntaxes,
      extensionSet: md.ExtensionSet.gitHubFlavored,
      encodeHtml: false,
    );
    final parser = md.BlockParser(lines, document);

    // The parser's own loop (BlockParser.parseLines), noting the line
    // each block starts on. A syntax that did not move on is not asked
    // again for the same line.
    final starts = <int>[];
    final shown = <bool>[];
    final neverMatch = <md.BlockSyntax>[];
    var at = 0;
    var stuck = 0;
    while (!parser.isDone) {
      final before = at;
      for (final syntax in parser.blockSyntaxes) {
        if (neverMatch.contains(syntax) || !syntax.canParse(parser)) continue;
        final node = syntax.parse(parser);
        at = _position(parser, lines, at);
        if (at != before) {
          neverMatch.clear();
          starts.add(before);
          shown.add(node != null);
        } else {
          neverMatch.add(syntax);
        }
        break;
      }
      // Nothing took the line (should not happen): leave it out.
      stuck = at == before ? stuck + 1 : 0;
      if (stuck > parser.blockSyntaxes.length) {
        parser.advance();
        at++;
        stuck = 0;
        neverMatch.clear();
      }
    }

    final blocks = <MarkdownBlock>[];
    for (var i = 0; i < starts.length; i++) {
      if (!shown[i]) continue;
      var end = i + 1 < starts.length ? starts[i + 1] : texts.length;
      while (end > starts[i] + 1 && texts[end - 1].trim().isEmpty) {
        end--;
      }
      blocks.add(
        MarkdownBlock(starts[i], texts.sublist(starts[i], end).join('\n')),
      );
    }
    return MarkdownBlocks(
      blocks,
      [
        for (final link in document.linkReferences.values)
          '[${link.label}]: <${link.destination}>'
              '${link.title == null ? '' : ' "${link.title!.replaceAll('"', r'\"')}"'}',
      ].join('\n'),
      texts.length,
    );
  }

  /// The line the parser stands on, looked for from [from] onwards.
  static int _position(md.BlockParser parser, List<md.Line> lines, int from) {
    if (parser.isDone) return lines.length;
    final current = parser.current;
    for (var i = from; i < lines.length; i++) {
      if (identical(lines[i], current)) return i;
    }
    return from;
  }

  final List<MarkdownBlock> blocks;

  /// The link definitions of the whole text (`[name]: address`), to give
  /// to every block: a block shown on its own would not know the links
  /// that are defined elsewhere.
  final String definitions;

  /// The number of lines of the whole text.
  final int lineCount;

  /// What to show for [block]: its text, and the definitions it may use.
  String sourceOf(MarkdownBlock block) =>
      definitions.isEmpty ? block.text : '${block.text}\n\n$definitions';
}
