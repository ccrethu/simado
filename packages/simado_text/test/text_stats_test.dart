import 'package:simado_text/simado_text.dart';
import 'package:test/test.dart';

void main() {
  test('words are counted, marks that stand alone are not', () {
    expect(countWords(''), 0);
    expect(countWords('   \n\t'), 0);
    expect(countWords('one'), 1);
    expect(countWords('# Hello\n\nSome *text* here.'), 4);
    expect(countWords('- [ ] Grüße an 世界, 3 mal'), 5);
    expect(countWords('| --- | --- |'), 0);
  });

  test('line and column count from 1', () {
    const text = 'ab\ncd\n\nxyz';
    expect(lineAndColumn(text, 0), (line: 1, column: 1));
    expect(lineAndColumn(text, 2), (line: 1, column: 3));
    expect(lineAndColumn(text, 3), (line: 2, column: 1));
    expect(lineAndColumn(text, 6), (line: 3, column: 1));
    expect(lineAndColumn(text, 10), (line: 4, column: 4));
  });

  test('an offset outside the text counts as its nearest end', () {
    expect(lineAndColumn('', 0), (line: 1, column: 1));
    expect(lineAndColumn('ab\nc', -1), (line: 1, column: 1));
    expect(lineAndColumn('ab\nc', 99), (line: 2, column: 2));
  });

  test('each line has its start', () {
    expect(lineStarts(''), [0]);
    expect(lineStarts('ab'), [0]);
    expect(lineStarts('ab\ncd\n\nxyz'), [0, 3, 6, 7]);
    expect(lineStarts('ab\n'), [0, 3]);
  });
}
