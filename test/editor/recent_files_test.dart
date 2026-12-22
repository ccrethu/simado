import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simado/editor/recent_files.dart';

void main() {
  test('the latest is first and each file is there once', () {
    final recent = RecentFiles()
      ..add('/a.md')
      ..add('/b.md')
      ..add('/a.md');
    expect(recent.paths, ['/a.md', '/b.md']);
  });

  test('no more than the limit are kept', () {
    final recent = RecentFiles();
    for (var i = 0; i < RecentFiles.limit + 5; i++) {
      recent.add('/$i.md');
    }
    expect(recent.paths, hasLength(RecentFiles.limit));
    expect(recent.paths.first, '/${RecentFiles.limit + 4}.md');
  });

  test('remove and clear', () {
    final recent = RecentFiles()
      ..add('/a.md')
      ..add('/b.md')
      ..remove('/b.md');
    expect(recent.paths, ['/a.md']);
    recent.clear();
    expect(recent.isEmpty, isTrue);
  });

  test('the list is kept for the next start', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    RecentFiles(store)
      ..add('/a.md')
      ..add('/b.md');
    expect(RecentFiles(store).paths, ['/b.md', '/a.md']);

    RecentFiles(store).clear();
    expect(RecentFiles(store).isEmpty, isTrue);
  });

  test('listeners hear of changes only', () {
    final recent = RecentFiles();
    var notified = 0;
    recent.addListener(() => notified++);
    recent
      ..add('/a.md')
      ..add('/a.md')
      ..remove('/x.md')
      ..clear()
      ..clear();
    expect(notified, 2);
  });
}
