import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:simado/editor/document.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('simado_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a new document has no file and no changes', () {
    final doc = Document();
    expect(doc.path, isNull);
    expect(doc.name, isNull);
    expect(doc.modified, isFalse);
  });

  test('typing marks the document as changed, undoing it clears the mark', () {
    final doc = Document();
    var notified = 0;
    doc.addListener(() => notified++);
    doc.text.text = '# Title';
    expect(doc.modified, isTrue);
    expect(notified, 1);
    doc.text.text = '';
    expect(doc.modified, isFalse);
    expect(notified, 2);
  });

  test('save and load keep the text', () async {
    final path = p.join(dir.path, 'note.md');
    final doc = Document()..text.text = '# Title\n\nGrüße, 世界\n';
    await doc.save(path);
    expect(doc.modified, isFalse);
    expect(doc.name, 'note.md');

    final again = Document();
    await again.load(path);
    expect(again.text.text, '# Title\n\nGrüße, 世界\n');
    expect(again.modified, isFalse);
    expect(again.folder, dir.path);
  });

  test(
    'a file is written back with its line ends and byte order mark',
    () async {
      final path = p.join(dir.path, 'windows.md');
      File(path).writeAsStringSync('\uFEFFone\r\ntwo\r\n');
      final doc = Document();
      await doc.load(path);
      expect(doc.text.text, 'one\ntwo\n');

      doc.text.text = 'one\ntwo\nthree\n';
      await doc.save();
      expect(File(path).readAsBytesSync(), [
        0xEF, 0xBB, 0xBF, //
        ...'one\r\ntwo\r\nthree\r\n'.codeUnits,
      ]);

      // A new document does not take the format over.
      final other = p.join(dir.path, 'plain.md');
      doc
        ..clear()
        ..text.text = 'a\nb\n';
      await doc.save(other);
      expect(File(other).readAsBytesSync(), 'a\nb\n'.codeUnits);
    },
  );

  test('a file that is not UTF-8 is refused and the document stays', () async {
    final path = p.join(dir.path, 'binary.md');
    File(path).writeAsBytesSync([0xff, 0xfe, 0x00, 0xc3]);
    final doc = Document()..text.text = 'mine';
    await expectLater(doc.load(path), throwsFormatException);
    expect(doc.text.text, 'mine');
    expect(doc.path, isNull);
  });

  test('clear starts an empty document without a file', () async {
    final path = p.join(dir.path, 'note.md');
    final doc = Document()..text.text = 'text';
    await doc.save(path);
    doc.clear();
    expect(doc.path, isNull);
    expect(doc.text.text, isEmpty);
    expect(doc.modified, isFalse);
  });
}
