import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:simado/editor/open_documents.dart';

void main() {
  late Directory dir;
  late OpenDocuments documents;

  String file(String name, [String text = 'text']) {
    final path = p.join(dir.path, name);
    File(path).writeAsStringSync(text);
    return path;
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('simado_test');
    documents = OpenDocuments();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('there is one empty document at the start', () {
    expect(documents.all, hasLength(1));
    expect(documents.active.isBlank, isTrue);
  });

  test('the first file takes the place of the empty document', () async {
    final opened = await documents.open(file('a.md'));
    expect(documents.all, [opened]);
    expect(documents.active.name, 'a.md');
  });

  test('further files are added and become the active one', () async {
    final a = await documents.open(file('a.md'));
    final b = await documents.open(file('b.md'));
    expect(documents.all, [a, b]);
    expect(documents.active, b);
  });

  test('a file that is open is shown, not opened twice', () async {
    final a = await documents.open(file('a.md'));
    await documents.open(file('b.md'));
    final again = await documents.open(p.join(dir.path, '.', 'a.md'));
    expect(again, same(a));
    expect(documents.all, hasLength(2));
    expect(documents.active, a);
  });

  test('a document with text keeps its place when a file is opened', () async {
    documents.active.text.text = 'draft';
    await documents.open(file('a.md'));
    expect(documents.all, hasLength(2));
    expect(documents.all.first.text.text, 'draft');
  });

  test('a file that cannot be read leaves everything as it was', () async {
    await expectLater(
      documents.open(p.join(dir.path, 'missing.md')),
      throwsA(isA<FileSystemException>()),
    );
    expect(documents.all, hasLength(1));
    expect(documents.active.isBlank, isTrue);
  });

  test(
    'closing shows a neighbour; closing the last leaves an empty one',
    () async {
      final a = await documents.open(file('a.md'));
      final b = await documents.open(file('b.md'));
      final c = await documents.open(file('c.md'));

      documents.close(c);
      expect(documents.active, b);

      documents.close(a);
      expect(documents.all, [b]);
      expect(documents.active, b);

      documents.close(b);
      expect(documents.all, hasLength(1));
      expect(documents.active.isBlank, isTrue);
    },
  );

  test(
    'closing a document before the active one keeps the active one',
    () async {
      final a = await documents.open(file('a.md'));
      await documents.open(file('b.md'));
      final c = await documents.open(file('c.md'));
      documents.close(a);
      expect(documents.active, c);
    },
  );

  test('next and previous go round', () async {
    final a = await documents.open(file('a.md'));
    final b = await documents.open(file('b.md'));
    documents.activateBy(1);
    expect(documents.active, a);
    documents.activateBy(-1);
    expect(documents.active, b);
  });

  test('listeners hear of changes inside a document', () async {
    final a = await documents.open(file('a.md'));
    var notified = 0;
    documents.addListener(() => notified++);
    a.text.text = 'changed';
    expect(notified, 1);
    expect(documents.modified, [a]);

    documents.close(a);
    notified = 0;
    documents.addNew();
    expect(notified, 1);
  });
}
