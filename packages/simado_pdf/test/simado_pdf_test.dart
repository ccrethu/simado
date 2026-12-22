import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:simado_pdf/simado_pdf.dart';
import 'package:test/test.dart';

import 'support.dart';

const sample = r'''
# Community garden

Notes for the **spring meeting**, see the [plan](https://example.org) and
*do not* forget ~~the old list~~. Inline `code here` and a formula $a^2$ in
the line, then some more words so that this paragraph runs over two lines.

## To do

- [x] Order the raised beds
- [ ] Ask about the *water connection*
- A plain item
  with a second line
  - nested one
  - nested two

1. First
2. Second

   A paragraph of its own in the second item.
3. Third

> Bring gloves.
>
> And a spade.

| Bed | Plants   | Count |
| --- | :------: | ----: |
| 1   | Tomatoes | 12 |
| 2   | Beans and **peas** | 4 |

```
simado notes.md
  indented    spaced
```

$$
V = \frac{a}{2}
$$

Broken: $\frac{1$ stays. A picture: ![a bed](bed.png) and one that is gone ![gone](none.png).

---

###### Small print
''';

void main() {
  String ascii(Uint8List bytes) => String.fromCharCodes(bytes);

  group('the formatted page', () {
    test('holds every kind of block, goes over pages and has its foot', () async {
      final formulas = {
        (source: 'a^2', display: false): FormulaPicture(
          png: png(80, 60),
          width: 20,
          height: 15,
          baseline: 11,
        ),
        (source: r'V = \frac{a}{2}', display: true): FormulaPicture(
          png: png(400, 160),
          width: 100,
          height: 40,
          baseline: 25,
        ),
      };
      final pages = <(int, int)>[];
      final footer = PdfFooter(
        name: 'garden.md',
        pages: (page, count) {
          pages.add((page, count));
          return 'Page $page of $count';
        },
      );
      final long = [
        sample,
        for (var i = 0; i < 40; i++) 'Paragraph $i of filler text. ' * 12,
        '```\n${[for (var i = 0; i < 90; i++) 'code line $i'].join('\n')}\n```',
      ].join('\n\n');
      final asked = <String>[];
      final pdf = await markdownPdf(
        long,
        pagesFor(footer: footer),
        formulas: formulas,
        picture: (source) {
          asked.add(source);
          return source == 'bed.png' ? png(120, 80) : null;
        },
      );
      // To look at: build/sample_view.pdf.
      File('${(Directory('build')..createSync()).path}/sample_view.pdf')
          .writeAsBytesSync(pdf);

      expect(ascii(pdf), startsWith('%PDF'));
      expect(pageCount(pdf), 8);
      expect(pages.last, (8, 8));
      // The link can be clicked, both formulas and the picture are in.
      expect(ascii(pdf), contains('https://example.org'));
      expect(
        '/Subtype/Image'.allMatches(ascii(pdf)).length,
        greaterThanOrEqualTo(3),
      );
      expect(asked, ['bed.png', 'none.png']);
    });

    test('without a foot there is none', () async {
      final pdf = await markdownPdf('One paragraph.', pagesFor());
      expect(pageCount(pdf), 1);
    });

    test('an empty text is an empty page', () async {
      expect(pageCount(await markdownPdf('', pagesFor())), 1);
      expect(pageCount(await markdownPdf('\n\n  \n', pagesFor())), 1);
    });

    test('what is longer than a page goes on on the next', () async {
      final words = 'word ' * 4000;
      final cases = {
        'a paragraph': words,
        'a heading': '# $words',
        'an item of a list': '- $words',
        'a later paragraph of an item': '1. short\n\n   $words',
        'a quote': '> $words',
        'a quote deep in a list': '- a\n  - b\n    > $words\n',
        'a table of many rows':
            '| A | B |\n| - | - |\n${'| cell | more |\n' * 200}',
        'a cell of a table': '| A | B |\n| - | - |\n| $words | b |\n',
        'code of many lines': '```\n${'line\n' * 400}```',
        'one line of code': '```\n${'x ' * 15000}\n```',
        'code in a quote': '> ```\n> ${'y ' * 20000}\n> ```\n',
      };
      for (final MapEntry(key: what, value: text) in cases.entries) {
        final pdf = await markdownPdf(text, pagesFor());
        expect(pageCount(pdf), greaterThan(1), reason: what);
      }
      // Large text: an item of a few hundred words is a page already.
      final large = await markdownPdf('- ${'word ' * 300}', pagesFor(size: 24));
      expect(pageCount(large), greaterThan(1));
    });

    test(
      'data without any space in it is laid out in reasonable time',
      () async {
        final data = 'Q' * 20000;
        final watch = Stopwatch()..start();
        for (final text in [
          'Data: $data end.',
          'Data: `$data` end.',
          '```\n$data\n```',
        ]) {
          expect(
            pageCount(await markdownPdf(text, pagesFor())),
            greaterThan(1),
          );
        }
        expect(
          pageCount(await textPdf('a\n$data\nb', pagesFor())),
          greaterThan(1),
        );
        expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
      },
    );

    test('a table wider than the paper stays on it', () async {
      final row = '| ${List.filled(12, 'a longer cell').join(' | ')} |';
      final rule = '| ${List.filled(12, '---').join(' | ')} |';
      final pdf = await markdownPdf('$row\n$rule\n$row\n', pagesFor());
      expect(pageCount(pdf), 1);
    });

    test('a picture that cannot be read is named by its text', () async {
      final pdf = await markdownPdf(
        '![broken](x.png) ![vector](x.svg)',
        pagesFor(),
        picture: (source) => Uint8List.fromList([1, 2, 3]),
      );
      expect(ascii(pdf), isNot(contains('/Subtype/Image')));
    });

    test('only web and mail addresses can be clicked', () async {
      final pdf = await markdownPdf(
        '[a](https://a.example) [b](mailto:b@b.example) '
        '[c](file:///etc/passwd) [d](javascript:alert(1)) [e](other.md)',
        pagesFor(),
      );
      expect(ascii(pdf), contains('a.example'));
      expect(ascii(pdf), contains('b.example'));
      expect(ascii(pdf), isNot(contains('passwd')));
      expect(ascii(pdf), isNot(contains('javascript')));
      expect('/Subtype/Link'.allMatches(ascii(pdf)), hasLength(2));
    });

    test('the paper and the fonts are those asked for', () async {
      final pdf = await markdownPdf(
        'Text and `code`.',
        PdfPages(
          format: PdfPageFormat.letter,
          look: PdfLook(
            family: family('DejaVuSerif', italic: 'Italic'),
            mono: family('DejaVuSansMono'),
            size: 12,
            lineHeight: 1.5,
          ),
        ),
      );
      expect(ascii(pdf), contains('612'));
      expect(ascii(pdf), contains('DejaVuSerif'));
      expect(ascii(pdf), contains('DejaVuSansMono'));
    });
  });

  group('the formulas of a text', () {
    test('are found wherever they stand, each once', () {
      expect(formulasOf(sample), {
        (source: 'a^2', display: false),
        (source: r'V = \frac{a}{2}', display: true),
        (source: r'\frac{1', display: false),
      });
      expect(
        formulasOf(r'''
- item with $x$
  > and a quote with $$y$$

| $x$ | \(z\) |
| --- | ----- |

`$not$` and a price of $5.
'''),
        {
          (source: 'x', display: false),
          (source: 'y', display: true),
          (source: 'z', display: false),
        },
      );
    });

    test('a text without formulas has none', () {
      expect(formulasOf('# Plain\n\ntext'), isEmpty);
    });
  });

  group('the text as it is written', () {
    test('goes over as many pages as it needs', () async {
      final text = [for (var i = 0; i < 300; i++) 'line $i'].join('\n');
      final pdf = await textPdf(text, pagesFor(size: 10.5, lineHeight: 1.4));
      File('${(Directory('build')..createSync()).path}/sample_text.pdf')
          .writeAsBytesSync(pdf);
      expect(pageCount(pdf), greaterThan(3));
      expect(pageCount(await textPdf('', pagesFor())), 1);
      // Windows line ends are no lines of their own.
      expect(
        pageCount(await textPdf('a\r\n' * 30, pagesFor())),
        pageCount(await textPdf('a\n' * 30, pagesFor())),
      );
    });

    test('a run without a space is cut where it gets too long', () {
      expect(breakable('short line'), ['short line']);
      final words = 'word ' * 1000;
      expect(breakable(words), [words]);
      final run = 'x' * (longestRun * 2 + 10);
      final parts = breakable('start $run end');
      expect(parts.map((part) => part.length), [
        'start '.length + longestRun,
        longestRun,
        10 + ' end'.length,
      ]);
      expect(parts.join(), 'start $run end');
    });

    test('keeps indents and spaces in a row', () {
      const fixed = '\u00a0';
      expect(printable('plain text'), 'plain text');
      expect(printable('  indented'), '$fixed${fixed}indented');
      expect(printable('\tstep'), '${fixed * 4}step');
      expect(printable('a   b'), 'a$fixed$fixed b');
      // An empty line keeps its height.
      expect(printable(''), fixed);
      expect(printable('   '), fixed);
    });
  });
}
