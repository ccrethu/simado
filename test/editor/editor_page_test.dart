import 'dart:io';

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/app.dart';
import 'package:simado/settings/settings.dart';

void main() {
  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('editor')), text);
    // The preview follows a moment after the last key.
    await tester.pump(const Duration(milliseconds: 250));
  }

  /// Opens the floating menu and chooses the entry with [label].
  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('typed Markdown appears formatted in the preview', (
    tester,
  ) async {
    await tester.pumpWidget(SimadoApp(settings: Settings()));
    expect(find.textContaining('Untitled'), findsOneWidget);

    await type(tester, '# Hello\n\nSome *text* here.');

    final preview = find.byType(Markdown);
    expect(
      find.descendant(of: preview, matching: find.text('Hello')),
      findsOneWidget,
    );
    expect(find.text('Untitled (changed)'), findsOneWidget);
    expect(find.textContaining('4 words'), findsOneWidget);
  });

  testWidgets('the menu holds the file commands, the views and the settings', (
    tester,
  ) async {
    await tester.pumpWidget(SimadoApp(settings: Settings()));
    expect(find.text('Open…'), findsNothing);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    for (final label in [
      'New',
      'Open…',
      'Save',
      'Save as…',
      'Close',
      'Text only',
      'Text and preview',
      'Preview only',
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
    await tester.pumpWidget(SimadoApp(settings: Settings()));
    await type(tester, '# Hello');

    await choose(tester, 'Text only');
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsNothing);

    await choose(tester, 'Preview only');
    expect(find.byKey(const Key('editor')), findsNothing);
    expect(find.byType(Markdown), findsOneWidget);

    await choose(tester, 'Text and preview');
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsOneWidget);
  });

  testWidgets('New and Close ask before they give up changes', (tester) async {
    await tester.pumpWidget(SimadoApp(settings: Settings()));
    await type(tester, 'draft');

    await choose(tester, 'New');
    expect(find.text('Save the changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled (changed)'), findsOneWidget);

    await choose(tester, 'Close');
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled'), findsOneWidget);
    expect(find.text('draft'), findsNothing);
  });

  testWidgets('a file given at the start is opened', (tester) async {
    final dir = Directory.systemTemp.createTempSync('simado_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/note.md')..writeAsStringSync('# From disk');

    await tester.runAsync(() async {
      await tester.pumpWidget(
        SimadoApp(settings: Settings(), initialPath: file.path),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();

    expect(find.text(file.path), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Markdown),
        matching: find.text('From disk'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the settings change the language, the theme and the mode', (
    tester,
  ) async {
    final settings = Settings();
    await tester.pumpWidget(SimadoApp(settings: settings));
    ThemeData theme() =>
        Theme.of(tester.element(find.byKey(const Key('editor'))));
    final before = theme().colorScheme.surface;

    await choose(tester, 'Settings…');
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
    expect(find.text('Unbenannt'), findsOneWidget);
    expect(find.byTooltip('Menü'), findsOneWidget);
  });
}
