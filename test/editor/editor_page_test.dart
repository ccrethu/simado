import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/editor/preview.dart';
import 'package:simado/editor/recent_files.dart';
import 'package:simado/editor/tab_strip.dart';
import 'package:simado/editor/view_mode.dart';
import 'package:simado/settings/settings.dart';
import 'package:simado/settings/text_look.dart';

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
      'Print…',
      'Export as PDF…',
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

  group('the menu of a tab', () {
    Future<void> choose(WidgetTester tester, String name, String entry) async {
      await tester.tap(tab(name), buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry));
      await tester.pumpAndSettle();
    }

    Future<void> openThree(WidgetTester tester) => pumpAppWithFiles(tester, [
      file('a.md', 'A'),
      file('b.md', 'B'),
      file('c.md', 'C'),
    ]);

    testWidgets('closes the tab it was opened on, not the one shown', (
      tester,
    ) async {
      await openThree(tester);
      await choose(tester, 'a.md', 'Close');
      expect(tab('a.md'), findsNothing);
      expect(tab('b.md'), findsOneWidget);
      expect(inPreview('C'), findsOneWidget);
    });

    testWidgets('closes the tabs to the right or to the left', (tester) async {
      await openThree(tester);
      await choose(tester, 'b.md', 'Close to the right');
      expect(tab('c.md'), findsNothing);
      expect(tab('a.md'), findsOneWidget);
      await choose(tester, 'b.md', 'Close to the left');
      expect(tab('a.md'), findsNothing);
      expect(tab('b.md'), findsOneWidget);
      expect(inPreview('B'), findsOneWidget);
    });

    testWidgets('offers no side where there is no tab', (tester) async {
      await openThree(tester);
      await tester.tap(tab('a.md'), buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      MenuItemButton entry(String label) =>
          tester.widget(find.widgetWithText(MenuItemButton, label));
      expect(entry('Close to the left').onPressed, isNull);
      expect(entry('Close to the right').onPressed, isNotNull);
      expect(entry('Close saved').onPressed, isNotNull);
    });

    testWidgets('closes all and leaves an empty document', (tester) async {
      await openThree(tester);
      await choose(tester, 'b.md', 'Close all');
      expect(tab('a.md'), findsNothing);
      expect(tab('b.md'), findsNothing);
      expect(tab('c.md'), findsNothing);
      expect(tab('Untitled'), findsOneWidget);
    });

    testWidgets('asks about changes, and "Cancel" keeps the rest', (
      tester,
    ) async {
      await openThree(tester);
      await tester.tap(tab('b.md'));
      await tester.pumpAndSettle();
      await typeText(tester, 'B changed');

      await choose(tester, 'a.md', 'Close all');
      expect(find.text('Save the changes?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tab('a.md'), findsNothing);
      expect(tab('• b.md'), findsOneWidget);
      expect(tab('c.md'), findsOneWidget);
    });

    testWidgets('closes the saved tabs and keeps those with changes', (
      tester,
    ) async {
      await openThree(tester);
      await tester.tap(tab('a.md'));
      await tester.pumpAndSettle();
      await typeText(tester, 'A changed');

      await choose(tester, 'c.md', 'Close saved');
      expect(find.text('Save the changes?'), findsNothing);
      expect(tab('• a.md'), findsOneWidget);
      expect(tab('b.md'), findsNothing);
      expect(tab('c.md'), findsNothing);

      await tester.tap(tab('• a.md'), buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      final entry = tester.widget<MenuItemButton>(
        find.widgetWithText(MenuItemButton, 'Close saved'),
      );
      expect(entry.onPressed, isNull);
    });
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

  testWidgets('the settings set font, size and spacing of text and preview', (
    tester,
  ) async {
    final settings = Settings();
    await tester.pumpWidget(testApp(settings: settings));
    await typeText(tester, 'One\n\nTwo');
    TextStyle editorStyle() =>
        tester.widget<TextField>(find.byKey(const Key('editor'))).style!;
    TextStyle pageStyle() => tester
        .widget<Text>(
          find
              .descendant(of: find.byType(Preview), matching: find.byType(Text))
              .first,
        )
        .textSpan!
        .style!;
    double gap() =>
        tester.getTopLeft(inPreview('Two')).dy -
        tester.getBottomLeft(inPreview('One')).dy;
    expect(editorStyle().fontFamily, 'monospace');
    expect(editorStyle().fontSize, 14);
    expect(pageStyle().fontSize, 16);
    expect(pageStyle().height, 1.5);
    expect(gap(), 12);

    await chooseFromMenu(tester, 'Settings…');
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(find.text('Line spacing'), findsNWidgets(2));
    expect(find.text('Paragraph spacing'), findsOneWidget);
    final reset = find.widgetWithText(TextButton, 'Reset to defaults');
    expect(tester.widget<TextButton>(reset).onPressed, isNull);

    // The editor in a font by its name.
    final editorFont = find.byKey(const Key('editor-font'));
    expect(find.byKey(const Key('editor-font-name')), findsNothing);
    await tester.tap(
      find.descendant(of: editorFont, matching: find.text('Other')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('editor-font-name')),
      'Fira Code',
    );
    await tester.pumpAndSettle();
    expect(settings.editorText.font, FontKind.custom);
    expect(editorStyle().fontFamily, 'Fira Code');

    // The preview with serifs.
    final serif = find.descendant(
      of: find.byKey(const Key('preview-font')),
      matching: find.text('Serif'),
    );
    await tester.ensureVisible(serif);
    await tester.tap(serif);
    await tester.pumpAndSettle();
    expect(settings.previewText.font, FontKind.serif);
    expect(pageStyle().fontFamily, 'serif');

    // A slider to its end.
    final size = find.descendant(
      of: find.byKey(const Key('preview-size')),
      matching: find.byType(Slider),
    );
    await tester.ensureVisible(size);
    await tester.drag(size, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(settings.previewText.size, TextLook.sizes.max);
    expect(pageStyle().fontSize, TextLook.sizes.max);

    // The rest without the dialog's sliders.
    settings.previewText = settings.previewText.copyWith(
      lineHeight: 2,
      blockSpacing: 30,
    );
    await tester.pumpAndSettle();
    expect(pageStyle().height, 2);
    expect(gap(), 30);

    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(settings.editorText, TextLook.editor);
    expect(settings.previewText, TextLook.preview);
    expect(editorStyle().fontFamily, 'monospace');
    expect(gap(), 12);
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

    testWidgets('a file that takes the place of the empty document scrolls '
        'together too', (tester) async {
      // The file's text field is there before the empty one is gone,
      // which must not take the new one off the preview.
      await pumpAppWithFiles(tester, [file('long.md', long)]);
      await tester.pumpAndSettle();
      expect(tab('long.md'), findsOneWidget);
      final text = position(tester, editor);
      final page = position(tester, preview);

      text.jumpTo(30 * linesPerSection * lineHeight(text, long));
      await tester.pump();
      final heading = find.descendant(
        of: preview,
        matching: find.text('Section 30'),
      );
      // The heading has some room above it in its block.
      expect(below(tester, preview, heading), closeTo(Preview.padding, 20));

      page.jumpTo(0);
      await tester.pump();
      expect(text.pixels, 0);
    });

    testWidgets('another size of the text keeps both at the same place', (
      tester,
    ) async {
      final settings = Settings();
      await tester.pumpWidget(testApp(settings: settings));
      await typeText(tester, long);
      await tester.pumpAndSettle();
      final text = position(tester, editor);
      final page = position(tester, preview);
      text.jumpTo(30 * linesPerSection * lineHeight(text, long));
      await tester.pump();
      final heading = find.descendant(
        of: preview,
        matching: find.text('Section 30'),
      );
      expect(below(tester, preview, heading), closeTo(Preview.padding, 20));

      settings
        ..editorText = TextLook.editor.copyWith(size: 20, lineHeight: 2)
        ..previewText = TextLook.preview.copyWith(size: 24, blockSpacing: 30);
      await tester.pumpAndSettle();
      // The text field keeps its place in pixels, which is now another
      // line: the preview shows the section of that line.
      final section = (text.pixels / lineHeight(text, long) / linesPerSection)
          .floor();
      final shown = find.descendant(
        of: preview,
        matching: find.text('Section $section'),
      );
      expect(section, lessThan(30));
      // At most one section of the bigger page above the top.
      expect(
        below(tester, preview, shown),
        inInclusiveRange(-400, Preview.padding),
      );
      text.jumpTo(text.maxScrollExtent);
      await tester.pump();
      expect(page.pixels, page.maxScrollExtent);
    });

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
