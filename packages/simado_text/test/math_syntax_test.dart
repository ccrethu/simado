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

  group('formula blocks', () {
    List<(int, String)> cut(String source) => [
      for (final block in MarkdownBlocks.split(
        source,
        blockSyntaxes: const [MathBlockSyntax()],
      ).blocks)
        (block.startLine, block.text),
    ];

    /// The formula blocks of [source] and the text that is left.
    (List<String>, String) parse(String source) {
      final document = md.Document(
        blockSyntaxes: const [MathBlockSyntax()],
        inlineSyntaxes: [MathInlineSyntax()],
        encodeHtml: false,
      );
      final blocks = <String>[];
      final rest = StringBuffer();
      for (final node in document.parseLines(source.split('\n'))) {
        if (node is md.Element && node.tag == MathBlockSyntax.tag) {
          blocks.add(node.textContent);
        } else {
          rest.writeln(node.textContent);
        }
      }
      return (blocks, rest.toString());
    }

    test('between lines of dollar signs, empty lines inside', () {
      const source = 'Before\n\n\$\$\na = b\n\nc = d\n\$\$\n\nAfter';
      expect(cut(source), [
        (0, 'Before'),
        (2, '\$\$\na = b\n\nc = d\n\$\$'),
        (8, 'After'),
      ]);
      expect(parse(source).$1, ['a = b\n\nc = d']);
    });

    test('between lines of brackets', () {
      expect(parse('\\[\nx^2\n\\]\ntext').$1, ['x^2']);
    });

    test('on one line with nothing else', () {
      expect(parse(r'$$E = mc^2$$').$1, ['E = mc^2']);
      expect(parse(r'\[ \frac{1}{2} \]').$1, [r'\frac{1}{2}']);
    });

    test('right after a paragraph, without an empty line', () {
      final (blocks, rest) = parse('So:\n\$\$\na\n\$\$\nand on.');
      expect(blocks, ['a']);
      expect(rest, contains('So:'));
      expect(rest, contains('and on.'));
    });

    test('a line with text around a formula keeps its text', () {
      final (blocks, rest) = parse(
        r'A sum: $$\sum x$$ and an integral \[ \int x \]',
      );
      expect(blocks, isEmpty);
      expect(rest, contains('A sum:'));
      expect(rest, contains('and an integral'));
    });

    test('a block that is not closed reaches to the end', () {
      expect(parse('\$\$\na\n\nb').$1, ['a\n\nb']);
    });
  });
}
