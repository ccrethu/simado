import 'dart:convert';

import 'package:simado_text/simado_text.dart';
import 'package:test/test.dart';

void main() {
  test('plain UTF-8 text is read as it is', () {
    final file = TextFile.decode(utf8.encode('# Title\n\nGrüße, 世界\n'));
    expect(file.text, '# Title\n\nGrüße, 世界\n');
    expect(file.format, const TextFormat());
    expect(file.encode(), utf8.encode('# Title\n\nGrüße, 世界\n'));
  });

  test('Windows line ends become "\\n" and are written back', () {
    final file = TextFile.decode(utf8.encode('one\r\ntwo\r\n'));
    expect(file.text, 'one\ntwo\n');
    expect(file.format, const TextFormat(crlf: true));
    expect(
      TextFile('one\ntwo\nthree\n', file.format).encode(),
      utf8.encode('one\r\ntwo\r\nthree\r\n'),
    );
  });

  test('a byte order mark is not part of the text and is written back', () {
    final bytes = [0xEF, 0xBB, 0xBF, ...utf8.encode('text')];
    final file = TextFile.decode(bytes);
    expect(file.text, 'text');
    expect(file.format, const TextFormat(bom: true));
    expect(file.encode(), bytes);
  });

  test('an empty file is an empty text', () {
    final file = TextFile.decode(const []);
    expect(file.text, isEmpty);
    expect(file.encode(), isEmpty);
  });

  test('bytes that are not UTF-8 are refused', () {
    expect(
      () => TextFile.decode(const [0xff, 0xfe, 0x00, 0xc3]),
      throwsFormatException,
    );
  });
}
