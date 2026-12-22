import 'package:simado_text/simado_text.dart';
import 'package:test/test.dart';

void main() {
  List<(int, String)> split(String source) => [
    for (final block in MarkdownBlocks.split(source).blocks)
      (block.startLine, block.text),
  ];

  test('headings and paragraphs are blocks with their lines', () {
    expect(split('# Title\n\nOne\ntwo.\n\n## Next\nThree.'), [
      (0, '# Title'),
      (2, 'One\ntwo.'),
      (5, '## Next'),
      (6, 'Three.'),
    ]);
  });

  test('a list is one block, also with empty lines between its items', () {
    expect(split('Before\n\n1. one\n\n2. two\n   more\n\nAfter'), [
      (0, 'Before'),
      (2, '1. one\n\n2. two\n   more'),
      (7, 'After'),
    ]);
  });

  test('code with empty lines, a table and a quote each stay whole', () {
    expect(
      split(
        '```\na\n\n# no heading\n```\n\n| a | b |\n| - | - |\n| 1 | 2 |\n\n> q\n> r',
      ),
      [
        (0, '```\na\n\n# no heading\n```'),
        (6, '| a | b |\n| - | - |\n| 1 | 2 |'),
        (10, '> q\n> r'),
      ],
    );
  });

  test('an underlined heading keeps its line', () {
    expect(split('Title\n=====\n\ntext'), [(0, 'Title\n====='), (3, 'text')]);
  });

  test('empty text and empty lines give no blocks', () {
    expect(split(''), isEmpty);
    expect(split('\n\n  \n'), isEmpty);
    expect(MarkdownBlocks.split('a\n\n').lineCount, 3);
  });

  test('link definitions are no blocks; every block gets them', () {
    final blocks = MarkdownBlocks.split(
      'See [the plan][plan].\n\n[plan]: https://example.org "The plan"\n\nEnd.',
    );
    expect(
      [for (final block in blocks.blocks) block.text],
      ['See [the plan][plan].', 'End.'],
    );
    expect(blocks.definitions, '[plan]: <https://example.org> "The plan"');
    expect(
      blocks.sourceOf(blocks.blocks.first),
      'See [the plan][plan].\n\n[plan]: <https://example.org> "The plan"',
    );
  });

  test('without definitions a block is shown as it is', () {
    final blocks = MarkdownBlocks.split('# A\n\ntext');
    expect(blocks.sourceOf(blocks.blocks.last), 'text');
  });
}
