import 'dart:io';

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/editor/recent_files.dart';
import 'package:simado/editor/tab_strip.dart';
import 'package:simado/editor/view_mode.dart';
import 'package:simado/settings/settings.dart';

import '../support.dart';

void main() {
  late Directory dir;

  String file(String name, String text) {
    final path = '${dir.path}/$name';
    File(path).writeAsStringSync(text);
    return path;
  }

  Finder inPreview(String text) =>
      find.descendant(of: find.byType(Markdown), matching: find.text(text));
  Finder tab(String name) =>
      find.descendant(of: find.byType(TabStrip), matching: find.text(name));

  setUp(() => dir = Directory.systemTemp.createTempSync('simado_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  testWidgets('typed Markdown appears formatted in the preview', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    expect(tab('Untitled'), findsOneWidget);

    await typeText(tester, '# Hello\n\nSome *text* here.');

    expect(inPreview('Hello'), findsOneWidget);
    expect(find.text('Untitled (changed)'), findsOneWidget);
    expect(tab('• Untitled'), findsOneWidget);
    expect(find.textContaining('4 words'), findsOneWidget);
  });

  testWidgets('the menu holds the file commands, the views and the settings', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    expect(find.text('Open…'), findsNothing);

    await openMenu(tester);
    for (final label in [
      'New',
      'Open…',
      'Open recent',
      'Save',
      'Save as…',
      'Close',
      'Text only',
      'Text and preview',
      'Preview only',
      'Next tab',
      'Previous tab',
      'Settings…',
      'Quit',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Ctrl+Shift+S'), findsOneWidget);
  });

  testWidgets('the view switches between text, both and preview', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await typeText(tester, '# Hello');

    await chooseFromMenu(tester, 'Text only');
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsNothing);

    await chooseFromMenu(tester, 'Preview only');
    expect(find.byKey(const Key('editor')), findsNothing);
    expect(find.byType(Markdown), findsOneWidget);

    await chooseFromMenu(tester, 'Text and preview');
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsOneWidget);
    // The text was kept while only the preview was shown.
    expect(find.text('# Hello'), findsOneWidget);
  });

  testWidgets('the switch in the bar changes the view as the menu does', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());

    await tester.tap(find.byTooltip('Preview only'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor')), findsNothing);
    expect(find.byType(Markdown), findsOneWidget);

    await tester.tap(find.byTooltip('Text only'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsNothing);

    // The menu shows the same view as chosen.
    await openMenu(tester);
    final chosen = tester.widget<RadioMenuButton<bool>>(
      find.ancestor(
        of: find.text('Text only'),
        matching: find.byType(RadioMenuButton<bool>),
      ),
    );
    expect(chosen.groupValue, isTrue);
  });

  testWidgets('files given at the start are opened in tabs', (tester) async {
    final a = file('a.md', '# From A');
    final b = file('b.md', '# From B');
    final recent = RecentFiles();
    await pumpAppWithFiles(tester, [a, b], recent: recent);

    expect(tab('a.md'), findsOneWidget);
    expect(tab('b.md'), findsOneWidget);
    expect(tab('Untitled'), findsNothing);
    // The last one is shown.
    expect(find.text(b), findsOneWidget);
    expect(inPreview('From B'), findsOneWidget);
    expect(recent.paths, [b, a]);

    await tester.tap(tab('a.md'));
    await tester.pumpAndSettle();
    expect(find.text(a), findsOneWidget);
    expect(inPreview('From A'), findsOneWidget);
    expect(inPreview('From B'), findsNothing);
  });

  testWidgets('each tab keeps its own text', (tester) async {
    await tester.pumpWidget(testApp());
    await typeText(tester, 'first');

    await chooseFromMenu(tester, 'New');
    expect(tab('Untitled'), findsOneWidget);
    expect(tab('• Untitled'), findsOneWidget);
    await typeText(tester, 'second');
    expect(inPreview('second'), findsOneWidget);

    await chooseFromMenu(tester, 'Next tab');
    expect(inPreview('first'), findsOneWidget);
    expect(inPreview('second'), findsNothing);
  });

  testWidgets('closing a tab asks before it gives up changes', (tester) async {
    await tester.pumpWidget(testApp());
    await typeText(tester, 'draft');

    await chooseFromMenu(tester, 'Close');
    expect(find.text('Save the changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled (changed)'), findsOneWidget);

    await tester.tap(find.byTooltip('Close Untitled'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    // The last tab leaves an empty document.
    expect(tab('Untitled'), findsOneWidget);
    expect(find.text('draft'), findsNothing);
  });

  testWidgets('closing one of two tabs shows the other', (tester) async {
    final a = file('a.md', '# From A');
    final b = file('b.md', '# From B');
    await pumpAppWithFiles(tester, [a, b]);

    await tester.tap(find.byTooltip('Close b.md'));
    await tester.pumpAndSettle();
    expect(tab('b.md'), findsNothing);
    expect(find.text(a), findsOneWidget);
    expect(inPreview('From A'), findsOneWidget);
  });

  testWidgets('recent files are in the menu, open again and can be cleared', (
    tester,
  ) async {
    final a = file('a.md', '# From A');
    final recent = RecentFiles();
    await tester.pumpWidget(testApp(recent: recent));

    await chooseFromMenu(tester, 'Open recent');
    expect(find.text('No recent files'), findsOneWidget);
    await tester.tapAt(const Offset(10, 300));
    await tester.pumpAndSettle();

    recent.add(a);
    await openMenu(tester);
    await tester.tap(find.text('Open recent'));
    await tester.pumpAndSettle();
    expect(find.text(dir.path), findsOneWidget);
    await tester.tap(find.text('a.md'));
    await settleFiles(tester);
    expect(tab('a.md'), findsOneWidget);
    expect(inPreview('From A'), findsOneWidget);

    await openMenu(tester);
    await tester.tap(find.text('Open recent'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear list'));
    await tester.pumpAndSettle();
    expect(recent.isEmpty, isTrue);
  });

  testWidgets('a recent file that is gone is reported and leaves the list', (
    tester,
  ) async {
    final gone = '${dir.path}/gone.md';
    final recent = RecentFiles()..add(gone);
    await tester.pumpWidget(testApp(recent: recent));

    await openMenu(tester);
    await tester.tap(find.text('Open recent'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('gone.md'));
    await settleFiles(tester);
    expect(find.text('gone.md is not there any more.'), findsOneWidget);
    expect(recent.isEmpty, isTrue);
  });

  testWidgets('the tabs, the view switch and the menu button are above the '
      'text or below it', (tester) async {
    final settings = Settings();
    await tester.pumpWidget(testApp(settings: settings));
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final tabs = find.byType(TabStrip);
    final editor = find.byKey(const Key('editor'));
    final menu = find.byTooltip('Menu');
    final views = find.byType(ViewSwitch);
    for (final part in [tabs, menu, views]) {
      expect(top(part), lessThan(top(editor)));
    }

    await chooseFromMenu(tester, 'Settings…');
    await tester.ensureVisible(find.text('Bottom'));
    await tester.tap(find.text('Bottom'));
    await tester.pumpAndSettle();
    expect(settings.tabsPosition, TabsPosition.bottom);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    for (final part in [tabs, menu, views]) {
      expect(top(part), greaterThan(top(editor)));
    }

    // Down there the menu opens upwards and stays inside the window.
    await openMenu(tester);
    expect(tester.getRect(find.text('Quit')).bottom, lessThan(600));
    expect(tester.getRect(find.text('New')).top, greaterThan(0));
  });

  testWidgets('the settings change the language, the theme and the mode', (
    tester,
  ) async {
    final settings = Settings();
    await tester.pumpWidget(testApp(settings: settings));
    ThemeData theme() =>
        Theme.of(tester.element(find.byKey(const Key('editor'))));
    final before = theme().colorScheme.surface;

    await chooseFromMenu(tester, 'Settings…');
    expect(find.text('Appearance'), findsOneWidget);

    // The window of the test is small: the language is further down.
    await tester.ensureVisible(find.text('Deutsch'));
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    expect(settings.language, 'de');
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(find.text('Erscheinungsbild'), findsOneWidget);

    await tester.ensureVisible(find.text('Dunkel'));
    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(theme().brightness, Brightness.dark);

    await tester.ensureVisible(find.byKey(const Key('theme-solarized')));
    await tester.tap(find.byKey(const Key('theme-solarized')));
    await tester.pumpAndSettle();
    expect(settings.preset.id, 'solarized');
    expect(theme().colorScheme.surface, const Color(0xFF002B36));
    expect(theme().colorScheme.surface, isNot(before));

    await tester.tap(find.text('Schließen'));
    await tester.pumpAndSettle();
    expect(find.text('Einstellungen'), findsNothing);
    expect(tab('Unbenannt'), findsOneWidget);
    expect(find.byTooltip('Menü'), findsOneWidget);
  });
}
