import 'dart:io';

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simado/app.dart';

void main() {
  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('editor')), text);
    // The preview follows a moment after the last key.
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets('typed Markdown appears formatted in the preview', (
    tester,
  ) async {
    await tester.pumpWidget(const SimadoApp());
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

  testWidgets('the view switches between text, both and preview', (
    tester,
  ) async {
    await tester.pumpWidget(const SimadoApp());
    await type(tester, '# Hello');

    await tester.tap(find.byTooltip('Text only'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsNothing);

    await tester.tap(find.byTooltip('Preview only'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor')), findsNothing);
    expect(find.byType(Markdown), findsOneWidget);

    await tester.tap(find.byTooltip('Text and preview'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('editor')), findsOneWidget);
    expect(find.byType(Markdown), findsOneWidget);
  });

  testWidgets('New asks before it gives up changes', (tester) async {
    await tester.pumpWidget(const SimadoApp());
    await type(tester, 'draft');

    await tester.tap(find.byTooltip('New (Ctrl+N)'));
    await tester.pumpAndSettle();
    expect(find.text('Save the changes?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled (changed)'), findsOneWidget);

    await tester.tap(find.byTooltip('New (Ctrl+N)'));
    await tester.pumpAndSettle();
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
      await tester.pumpWidget(SimadoApp(initialPath: file.path));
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
}
