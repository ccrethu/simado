import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The four cuts of a font, as the bytes of their TrueType files.
class PdfFamily {
  const PdfFamily({
    required this.regular,
    required this.bold,
    required this.italic,
    required this.boldItalic,
  });

  final Uint8List regular;
  final Uint8List bold;
  final Uint8List italic;
  final Uint8List boldItalic;
}

/// How the text of a PDF is set. Sizes are in points (1/72 inch).
class PdfLook {
  const PdfLook({
    required this.family,
    required this.mono,
    required this.size,
    required this.lineHeight,
    this.blockSpacing = 9,
  });

  /// The font of the text.
  final PdfFamily family;

  /// The font of code, in fixed width.
  final PdfFamily mono;

  /// The size of the text.
  final double size;

  /// The height of a line, as a multiple of [size].
  final double lineHeight;

  /// The room between two paragraphs.
  final double blockSpacing;
}

/// What stands at the foot of every page: [name] on the left, and on
/// the right what [pages] makes of the page's number and their count.
class PdfFooter {
  const PdfFooter({required this.name, required this.pages});

  final String name;
  final String Function(int page, int count) pages;
}

/// The paper and what is the same on all its pages: margins, fonts and
/// the foot.
class PdfPages {
  PdfPages({required PdfPageFormat format, required this.look, this.footer})
    : format = format.copyWith(
        marginLeft: margin,
        marginTop: margin,
        marginRight: margin,
        marginBottom: margin,
      ),
      text = _fonts(look.family),
      mono = _fonts(look.mono);

  /// The room around the text: 2 cm.
  static const margin = 2 * PdfPageFormat.cm;

  /// What a line of the fonts used here is high without more room, as a
  /// multiple of the size.
  static const _naturalLine = 1.164;

  static const grey = PdfColor.fromInt(0xFF666666);

  final PdfPageFormat format;
  final PdfLook look;
  final PdfFooter? footer;

  /// The fonts of the text and of code: regular, bold, italic, both.
  final List<pw.Font> text;
  final List<pw.Font> mono;

  static List<pw.Font> _fonts(PdfFamily family) => [
    for (final bytes in [
      family.regular,
      family.bold,
      family.italic,
      family.boldItalic,
    ])
      pw.Font.ttf(ByteData.sublistView(bytes)),
  ];

  /// The width the text has between the margins.
  double get width => format.availableWidth;

  /// The height a page has for text.
  double get height =>
      format.availableHeight - (footer == null ? 0 : _footHeight);

  double get _footSize => 8;
  double get _footHeight => _footSize * 3;

  /// A style in [fonts] ([text] or [mono]) of [size], with the line
  /// height of [look].
  pw.TextStyle style(List<pw.Font> fonts, {double? size}) {
    final points = size ?? look.size;
    return pw.TextStyle(
      font: fonts[0],
      fontNormal: fonts[0],
      fontBold: fonts[1],
      fontItalic: fonts[2],
      fontBoldItalic: fonts[3],
      // Signs one font lacks come from the other.
      fontFallback: [text[0], mono[0]],
      fontSize: points,
      lineSpacing: (look.lineHeight - _naturalLine) * points,
    );
  }

  /// The file with [blocks] one below the other, on as many pages as
  /// they need.
  Future<Uint8List> save(List<pw.Widget> blocks, {String? title}) {
    final document = pw.Document(title: title ?? footer?.name);
    final foot = footer;
    document.addPage(
      pw.MultiPage(
        pageFormat: format,
        maxPages: 100000,
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        theme: pw.ThemeData(defaultTextStyle: style(text)),
        footer: foot == null
            ? null
            : (context) => pw.Container(
                height: _footHeight,
                alignment: pw.Alignment.bottomCenter,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    for (final part in [
                      foot.name,
                      foot.pages(context.pageNumber, context.pagesCount),
                    ])
                      pw.Text(
                        part,
                        style: pw.TextStyle(
                          font: text[0],
                          fontSize: _footSize,
                          color: grey,
                        ),
                      ),
                  ],
                ),
              ),
        // Nothing to print is an empty page, not a file without pages.
        build: (context) => blocks.isEmpty ? [pw.SizedBox(height: 1)] : blocks,
      ),
    );
    return document.save();
  }
}
