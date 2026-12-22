import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as im;
import 'package:pdf/pdf.dart';
import 'package:simado_pdf/simado_pdf.dart';

/// The fonts the app brings, read from its assets.
PdfFamily family(String name, {String italic = 'Oblique'}) {
  Uint8List read(String cut) =>
      File('../../assets/fonts/$name$cut.ttf').readAsBytesSync();
  return PdfFamily(
    regular: read(''),
    bold: read('-Bold'),
    italic: read('-$italic'),
    boldItalic: read('-Bold$italic'),
  );
}

PdfPages pagesFor({
  double size = 12,
  double lineHeight = 1.5,
  PdfFooter? footer,
  PdfPageFormat format = PdfPageFormat.a4,
}) => PdfPages(
  format: format,
  look: PdfLook(
    family: family('DejaVuSans'),
    mono: family('DejaVuSansMono'),
    size: size,
    lineHeight: lineHeight,
  ),
  footer: footer,
);

/// A grey picture of [width] by [height] pixels, as a PNG file.
Uint8List png(int width, int height) => im.encodePng(
  im.fill(
    im.Image(width: width, height: height),
    color: im.ColorRgb8(90, 90, 90),
  ),
);

/// How many pages the PDF in [bytes] has.
int pageCount(Uint8List bytes) =>
    RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(bytes)).length;
