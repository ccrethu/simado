import 'dart:io';

import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/editor/preview.dart';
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
      find.descendant(of: find.byType(Preview), matching: find.text(text));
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
    expect(find.byType(Preview), findsNothing);

    await chooseFromMenu(tester, 'Preview only');
    expect(find.byKey(const Key('editor')), findsNothing);
    expect(find.byType(Preview), findsOneWidget);

    await chooseFromMenu(tester, 'Text and preview');
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Preview), findsOneWidget);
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
    expect(find.byType(Preview), findsOneWidget);

    await tester.tap(find.byTooltip('Text only'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Preview), findsNothing);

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
      'text', (tester) async {
    await tester.pumpWidget(testApp());
    final editor = tester.getTopLeft(find.byKey(const Key('editor'))).dy;
    for (final part in [
      find.byType(TabStrip),
      find.byType(ViewSwitch),
      find.byTooltip('Menu'),
    ]) {
      expect(tester.getBottomLeft(part).dy, lessThanOrEqualTo(editor));
    }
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

  group('text and preview scroll together', () {
    // 60 sections of a heading and nine lines, none long enough to wrap.
    final long = [
      for (var i = 0; i < 60; i++) ...[
        '## Section $i',
        '',
        for (var j = 0; j < 4; j++) ...['Line $j of section $i.', ''],
      ],
    ].join('\n');
    const linesPerSection = 10;

    ScrollPosition position(WidgetTester tester, Finder pane) => tester
        .state<ScrollableState>(
          find.descendant(of: pane, matching: find.byType(Scrollable)).first,
        )
        .position;
    final editor = find.byKey(const Key('editor'));
    final preview = find.byType(Preview);

    /// The height of a line of the text field showing [content], from
    /// the height of all of it.
    double lineHeight(ScrollPosition text, String content) =>
        (text.maxScrollExtent + text.viewportDimension) /
        (content.split('\n').length);

    /// How far below the top of its pane [text] is drawn.
    double below(WidgetTester tester, Finder pane, Finder text) =>
        tester.getTopLeft(text).dy - tester.getTopLeft(pane).dy;

    testWidgets('scrolling the text brings the same section up in the '
        'preview', (tester) async {
      await tester.pumpWidget(testApp());
      await typeText(tester, long);
      await tester.pumpAndSettle();
      final text = position(tester, editor);
      final page = position(tester, preview);
      text.jumpTo(0);
      await tester.pump();
      expect(page.pixels, 0);

      // Section 30 to the top of the text: its heading's line times the
      // height of a line.
      text.jumpTo(30 * linesPerSection * lineHeight(text, long));
      await tester.pump();
      final heading = find.descendant(
        of: preview,
        matching: find.text('Section 30'),
      );
      expect(heading, findsOneWidget);
      expect(below(tester, preview, heading), inInclusiveRange(0, 60));

      text.jumpTo(text.maxScrollExtent);
      await tester.pump();
      expect(page.pixels, page.maxScrollExtent);
    });

    testWidgets('scrolling the preview brings the same section up in the '
        'text', (tester) async {
      await tester.pumpWidget(testApp());
      await typeText(tester, long);
      await tester.pumpAndSettle();
      final text = position(tester, editor);
      final page = position(tester, preview);
      text.jumpTo(0);
      await tester.pump();

      page.jumpTo(page.maxScrollExtent / 2);
      await tester.pump();
      // The same share of the text, as all sections are alike.
      expect(text.pixels / text.maxScrollExtent, closeTo(0.5, 0.05));

      page.jumpTo(0);
      await tester.pump();
      expect(text.pixels, 0);
    });

    testWidgets('a picture-high block in the preview does not shift what '
        'follows', (tester) async {
      // A table is much taller in the preview than its lines in the text.
      final table = [
        '| a | b |',
        '| - | - |',
        for (var i = 0; i < 40; i++) '| $i | row |',
      ].join('\n');
      await tester.pumpWidget(testApp());
      await typeText(tester, '$table\n\n$long');
      await tester.pumpAndSettle();
      final text = position(tester, editor);
      final all = '$table\n\n$long';
      text.jumpTo((43 + 20 * linesPerSection) * lineHeight(text, all));
      await tester.pump();
      final heading = find.descendant(
        of: preview,
        matching: find.text('Section 20'),
      );
      expect(heading, findsOneWidget);
      expect(below(tester, preview, heading), inInclusiveRange(0, 60));
    });
  });

  testWidgets('a short preview starts at the top of its pane', (tester) async {
    await tester.pumpWidget(testApp());
    await typeText(tester, '# Title');
    final pane = tester.getRect(find.byType(Preview));
    final editor = tester.getRect(find.byKey(const Key('editor')));
    expect(pane.top, editor.top);
    expect(pane.bottom, editor.bottom);
    final title = find.descendant(
      of: find.byType(Preview),
      matching: find.text('Title'),
    );
    expect(tester.getTopLeft(title).dy - pane.top, lessThan(60));
  });

  testWidgets('links defined elsewhere in the text work in every block', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await typeText(
      tester,
      'See [the plan][plan] and a note[^1].\n\n'
      '[plan]: https://example.org\n\n[^1]: The note.',
    );
    Finder inPreview(String part) => find.descendant(
      of: find.byType(Preview),
      matching: find.textContaining(part),
    );
    // The link is a link (its name without the brackets), and the
    // definition is not shown as text.
    expect(inPreview('the plan'), findsOneWidget);
    expect(inPreview('[the plan]'), findsNothing);
    expect(inPreview('example.org'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('formulas', () {
    Finder math() =>
        find.descendant(of: find.byType(Preview), matching: find.byType(Math));

    testWidgets('are drawn inside a line and as a block', (tester) async {
      await tester.pumpWidget(testApp());
      await typeText(
        tester,
        'With \$a^2 + b^2 = c^2\$ in the line.\n\n'
        '\$\$\n\\frac{1}{2}\n\n+ x\n\$\$\n\nAfter.',
      );
      expect(math(), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      // The block with an empty line inside is one block: the text after
      // it is where it belongs.
      expect(
        find.descendant(
          of: find.byType(Preview),
          matching: find.text('After.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('text around a formula on the same line stays', (tester) async {
      await tester.pumpWidget(testApp());
      await typeText(
        tester,
        'A sum: \$\$\\sum x\$\$ and an integral \\[ \\int x \\] here.',
      );
      expect(math(), findsNWidgets(2));
      for (final part in ['A sum:', 'and an integral', 'here.']) {
        expect(
          find.descendant(
            of: find.byType(Preview),
            matching: find.textContaining(part, findRichText: true),
          ),
          findsWidgets,
          reason: part,
        );
      }
    });

    testWidgets('money and brackets stay text', (tester) async {
      await tester.pumpWidget(testApp());
      await typeText(tester, 'It costs \$5 and \$10, see ( the note ).');
      expect(math(), findsNothing);
      expect(
        find.descendant(
          of: find.byType(Preview),
          matching: find.textContaining('( the note )'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a formula with a mistake does not break the page', (
      tester,
    ) async {
      await tester.pumpWidget(testApp());
      await typeText(tester, 'Broken \$\\frac{1\$ here.\n\nNext.');
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(of: find.byType(Preview), matching: find.text('Next.')),
        findsOneWidget,
      );
    });
  });
}
