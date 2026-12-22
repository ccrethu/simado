import 'package:markdown/markdown.dart' as md;
import 'package:simado_text/simado_text.dart';
import 'package:test/test.dart';

/// The formulas found in [line], each as its style and its source.
List<(String, String)> formulas(String line) {
  final document = md.Document(
    inlineSyntaxes: [MathInlineSyntax()],
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  );
  final found = <(String, String)>[];
  void visit(md.Node node) {
    if (node is! md.Element) return;
    if (node.tag == MathInlineSyntax.tag) {
      found.add((
        node.attributes[MathInlineSyntax.styleAttribute]!,
        node.textContent,
      ));
    }
    node.children?.forEach(visit);
  }

  document.parseLines([line]).forEach(visit);
  return found;
}

void main() {
  test('formulas in a line', () {
    expect(formulas(r'Here $a^2 + b^2 = c^2$ holds.'), [
      ('text', 'a^2 + b^2 = c^2'),
    ]);
    expect(formulas(r'Here \(x_1\) and $y$.'), [
      ('text', 'x_1'),
      ('text', 'y'),
    ]);
    expect(formulas(r'($x$)'), [('text', 'x')]);
  });

  test('formulas set off', () {
    expect(formulas(r'So $$E = mc^2$$ it is.'), [('display', 'E = mc^2')]);
    expect(formulas(r'\[ \frac{1}{2} \]'), [('display', r'\frac{1}{2}')]);
  });

  test('LaTeX commands and escaped signs stay in the formula', () {
    expect(formulas(r'$\frac{a}{b} \cdot 5\$$'), [
      ('text', r'\frac{a}{b} \cdot 5\$'),
    ]);
    expect(formulas(r'$a_i * b_i * c$'), [('text', 'a_i * b_i * c')]);
  });

  test('money is no formula', () {
    expect(formulas(r'It costs $5 and $10.'), isEmpty);
    expect(formulas(r'From $ 5 to $ 10'), isEmpty);
    expect(formulas(r'Only $5'), isEmpty);
    expect(formulas(r'A plain \$5 and \$6 here'), isEmpty);
  });

  test('brackets with spaces are no formulas', () {
    expect(formulas('see ( the note ) and [ this ] too'), isEmpty);
  });

  test('code is no formula', () {
    expect(formulas(r'Type `$a$` for it.'), isEmpty);
  });

  test('a formula does not reach over a line end', () {
    final document = md.Document(inlineSyntaxes: [MathInlineSyntax()]);
    final nodes = document.parseLines([r'one $a', r'b$ two']);
    expect(md.renderToHtml(nodes), isNot(contains('latex')));
  });

  test(
    'blocks of formulas are cut as one block when their syntax is given',
    () {
      const source = 'Before\n\n\$\$\na = b\n\nc = d\n\$\$\n\nAfter';
      final cut = MarkdownBlocks.split(source, blockSyntaxes: [_Fence()]);
      expect(
        [for (final block in cut.blocks) (block.startLine, block.text)],
        [(0, 'Before'), (2, '\$\$\na = b\n\nc = d\n\$\$'), (8, 'After')],
      );
    },
  );
}

/// A block between two lines of "$$", as the app's formula blocks are.
class _Fence extends md.BlockSyntax {
  @override
  RegExp get pattern => RegExp(r'^\$\$$');

  @override
  md.Node parse(md.BlockParser parser) {
    parser.advance();
    final lines = <String>[];
    while (!parser.isDone && !pattern.hasMatch(parser.current.content)) {
      lines.add(parser.current.content);
      parser.advance();
    }
    if (!parser.isDone) parser.advance();
    return md.Element.text('pre', lines.join('\n'));
  }
}
