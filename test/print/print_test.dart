import 'dart:convert';
import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:simado/print/paper.dart';
import 'package:simado/settings/settings.dart';
import 'package:simado/settings/text_look.dart';

import '../support.dart';

/// Answers the question for a file to save with [path].
class _SaveTo extends FileSelectorPlatform {
  _SaveTo(this.path);

  final String? path;
  String? suggested;
  List<XTypeGroup>? types;

  @override
  Future<FileSaveLocation?> getSaveLocation({
    List<XTypeGroup>? acceptedTypeGroups,
    SaveDialogOptions options = const SaveDialogOptions(),
  }) async {
    suggested = options.suggestedName;
    types = acceptedTypeGroups;
    return path == null ? null : FileSaveLocation(path!);
  }
}

/// A red bar of 40 by 20 pixels as a PNG file.
final _dot = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAACgAAAAUCAIAAABwJOjsAAAAJ0lEQVR42mM8oaHBMBCA'
  'iWGAwKjFoxaPWjxq8ajFoxaPWjxqMf0BABx5AUDXN5muAAAAAElFTkSuQmCC',
);

const _text = r'''
# Garden

Beds need $a \cdot b$ of soil, see the [plan](https://example.org).

$$
V = \frac{a \cdot b \cdot h}{2} + \sqrt{x^2 + y^2}
$$

A sum: $$\sum_{i=0}^{n} \frac{a_i}{1 + x^2}$$ in the line, and a broken
one: $\frac{1$ stays readable.

- [x] Order the *beds*
- [ ] Ask about **water**

| Bed | Plants   |
| --- | -------- |
| 1   | Tomatoes |

![a dot](dot.png) and ![none](gone.png)

```
simado  notes.md
```
''';

void main() {
  late Directory dir;
  final out = Directory('build/print_renders');

  setUpAll(() async {
    out.createSync(recursive: true);
    // The fonts of the formulas, which a test does not load by itself.
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    ) as List<dynamic>;
    for (final entry in manifest.cast<Map<String, dynamic>>()) {
      final family = entry['family'] as String;
      if (!family.contains('flutter_math_fork')) continue;
      final loader = FontLoader(family);
      for (final font
          in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });

  setUp(() => dir = Directory.systemTemp.createTempSync('simado_print'));
  tearDown(() => dir.deleteSync(recursive: true));

  /// Starts the app with [_text] as garden.md; what it prints comes back
  /// by [printed] as a function that makes the PDF file.
  Future<Settings> start(
    WidgetTester tester,
    void Function(String name, Future<Uint8List> Function(PdfPageFormat))
    printed, {
    Settings? settings,
  }) async {
    File('${dir.path}/dot.png').writeAsBytesSync(_dot);
    final path = '${dir.path}/garden.md';
    File(path).writeAsStringSync(_text);
    final chosen = settings ?? Settings();
    await pumpAppWithFiles(
      tester,
      [path],
      settings: chosen,
      printPdf: (name, build) async => printed(name, build),
    );
    await tester.pumpAndSettle();
    return chosen;
  }

  Future<Uint8List> make(
    WidgetTester tester,
    Future<Uint8List> Function(PdfPageFormat) build, [
    PdfPageFormat format = PdfPageFormat.a4,
  ]) async => (await tester.runAsync(() => build(format)))!;

  String ascii(Uint8List bytes) => String.fromCharCodes(bytes);

  testWidgets('printing offers what is on the screen and prints the '
      'formatted page', (tester) async {
    String? name;
    Future<Uint8List> Function(PdfPageFormat)? build;
    await start(tester, (n, b) {
      name = n;
      build = b;
    });

    await chooseFromMenu(tester, 'Print…');
    expect(find.text('Print'), findsNWidgets(2));
    // Text and preview are shown: the preview is offered. A printer's
    // paper is not asked for here.
    final content = tester.widget<SegmentedButton<Object?>>(
      find.descendant(
        of: find.byKey(const Key('print-content')),
        matching: find.byWidgetPredicate((w) => w is SegmentedButton),
      ),
    );
    expect(content.selected.single.toString(), 'PrintContent.preview');
    expect(find.byKey(const Key('print-paper')), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Print'));
    await settleFiles(tester);
    expect(name, 'garden.md');
    final pdf = await make(tester, build!);
    File('${out.path}/preview.pdf').writeAsBytesSync(pdf);
    expect(ascii(pdf), startsWith('%PDF'));
    expect(ascii(pdf), contains('example.org'));
    // Three formulas and the picture beside the file; the broken
    // formula has no picture.
    expect(
      '/Subtype/Image'.allMatches(ascii(pdf)).length,
      greaterThanOrEqualTo(4),
    );

    // The same for another paper, as a print dialog may ask.
    final letter = await make(tester, build!, PdfPageFormat.letter);
    expect(ascii(letter), contains('612'));
  });

  testWidgets('with only the text shown, the text is offered and printed '
      'as it is written', (tester) async {
    Future<Uint8List> Function(PdfPageFormat)? build;
    await start(tester, (n, b) => build = b);
    await chooseFromMenu(tester, 'Text only');

    await chooseFromMenu(tester, 'Print…');
    await tester.tap(find.widgetWithText(FilledButton, 'Print'));
    await settleFiles(tester);
    final pdf = await make(tester, build!);
    File('${out.path}/text.pdf').writeAsBytesSync(pdf);
    expect(ascii(pdf), startsWith('%PDF'));
    // No pictures and no links: the text only.
    expect(ascii(pdf), isNot(contains('/Subtype/Image')));
    expect(ascii(pdf), isNot(contains('/URI')));
  });

  testWidgets('cancelling prints nothing', (tester) async {
    var printed = false;
    await start(tester, (n, b) => printed = true);
    await chooseFromMenu(tester, 'Print…');
    await tester.tap(find.text('Cancel'));
    await settleFiles(tester);
    expect(printed, isFalse);
    expect(find.text('Cancel'), findsNothing);
  });

  testWidgets('exporting writes a PDF file on the chosen paper, without '
      'the foot when it is switched off', (tester) async {
    final target = '${dir.path}/out';
    final dialog = _SaveTo(target);
    FileSelectorPlatform.instance = dialog;
    final settings = await start(tester, (n, b) {});

    await chooseFromMenu(tester, 'Export as PDF…');
    expect(find.text('Export as PDF'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('print-content')),
        matching: find.text('Text'),
      ),
    );
    await tester.pumpAndSettle();
    // The test runs as in the United States, where Letter is offered.
    await tester.tap(find.text('A4'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('print-footer')));
    await tester.pumpAndSettle();
    expect(settings.paper, Paper.a4);
    expect(settings.pageFooter, isFalse);

    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await settleFiles(tester);
    expect(dialog.suggested, 'garden.pdf');
    expect(dialog.types!.single.extensions, ['pdf']);
    // The name was typed without an ending.
    final pdf = File('$target.pdf').readAsBytesSync();
    expect(ascii(pdf), startsWith('%PDF'));
    expect(ascii(pdf), contains('595.27'));
    expect(ascii(pdf), isNot(contains('/Subtype/Image')));
  });

  testWidgets('no file chosen, no file written', (tester) async {
    FileSelectorPlatform.instance = _SaveTo(null);
    await start(tester, (n, b) {});
    await chooseFromMenu(tester, 'Export as PDF…');
    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await settleFiles(tester);
    expect(dir.listSync().whereType<File>().map((f) => f.path), [
      '${dir.path}/dot.png',
      '${dir.path}/garden.md',
    ]);
  });

  testWidgets('the settings for the text reach the paper', (tester) async {
    Future<Uint8List> Function(PdfPageFormat)? build;
    final settings = Settings()
      ..previewText = TextLook.preview.copyWith(
        font: FontKind.serif,
        size: 24,
        lineHeight: 2,
      );
    await start(tester, (n, b) => build = b, settings: settings);
    await chooseFromMenu(tester, 'Print…');
    await tester.tap(find.widgetWithText(FilledButton, 'Print'));
    await settleFiles(tester);
    final pdf = await make(tester, build!);
    File('${out.path}/preview_serif_big.pdf').writeAsBytesSync(pdf);
    expect(ascii(pdf), contains('DejaVuSerif'));
  });
}
