import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import 'pdf_page.dart';

/// [text] as it is written, line by line in the fixed-width font of
/// [pages]. A line that is longer than the paper is wide goes on in the
/// next row.
Future<Uint8List> textPdf(String text, PdfPages pages) {
  final style = pages.style(pages.mono);
  return pages.save([
    for (final line in text.replaceAll('\r\n', '\n').split('\n'))
      for (final part in breakable(line))
        // A line can be longer than a page is high.
        pw.Text(printable(part), style: style, overflow: pw.TextOverflow.span),
  ]);
}

/// The longest run of characters without a space that is laid out in
/// one piece. Fitting a run into rows takes the longer the longer it
/// is: one of some ten thousand characters (data pasted into a text)
/// would keep the program busy for minutes.
const longestRun = 600;

/// [line] in parts none of which has a run without a space longer than
/// [longestRun]: such a run is cut there. Nearly every line is one part.
List<String> breakable(String line) {
  if (line.length <= longestRun) return [line];
  final parts = <String>[];
  final part = StringBuffer();
  var run = 0;
  for (final rune in line.runes) {
    final space = rune == 0x20 || rune == 0x09;
    if (!space && run == longestRun) {
      parts.add(part.toString());
      part.clear();
      run = 0;
    }
    part.writeCharCode(rune);
    run = space ? 0 : run + 1;
  }
  parts.add(part.toString());
  return parts;
}

/// [line] so that its spaces are printed as they are typed: indents and
/// several spaces in a row are kept, tabs are four spaces wide. An empty
/// line keeps its height.
String printable(String line) {
  const fixed = '\u00a0';
  final spaced = line.replaceAll('\t', '    ');
  if (spaced.trim().isEmpty) return fixed;
  final indent = spaced.length - spaced.trimLeft().length;
  return fixed * indent +
      spaced
          .substring(indent)
          // All spaces of a run but the last, where the line may break.
          .replaceAllMapped(
            RegExp(' {2,}'),
            (run) => '${fixed * (run[0]!.length - 1)} ',
          );
}
