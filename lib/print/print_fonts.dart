import 'package:flutter/services.dart';
import 'package:simado_pdf/simado_pdf.dart';

import '../settings/text_look.dart';

/// The fonts printed pages are set in. A PDF file needs the font's file,
/// and those of the system cannot be had: so the app brings its own, one
/// for each kind.
class PrintFonts {
  PrintFonts._(this._families);

  static const _folder = 'assets/fonts';
  static const _files = {
    FontKind.sans: ('DejaVuSans', 'Oblique'),
    FontKind.serif: ('DejaVuSerif', 'Italic'),
    FontKind.mono: ('DejaVuSansMono', 'Oblique'),
  };

  static PrintFonts? _loaded;

  final Map<FontKind, PdfFamily> _families;

  /// The fonts, read once from what the app brings.
  static Future<PrintFonts> load([AssetBundle? bundle]) async =>
      _loaded ??= await _read(bundle ?? rootBundle);

  static Future<PrintFonts> _read(AssetBundle bundle) async {
    Future<Uint8List> cut(String name) async =>
        (await bundle.load('$_folder/$name.ttf')).buffer.asUint8List();
    return PrintFonts._({
      for (final MapEntry(key: kind, value: (name, italic)) in _files.entries)
        kind: PdfFamily(
          regular: await cut(name),
          bold: await cut('$name-Bold'),
          italic: await cut('$name-$italic'),
          boldItalic: await cut('$name-Bold$italic'),
        ),
    });
  }

  /// [look] for paper: a point for every pixel of the screen's sizes
  /// ([MarkdownWidgets.pixel]). A font chosen by its name is one of the
  /// system: [fallback] stands in for it.
  PdfLook lookFor(TextLook look, {required FontKind fallback}) => PdfLook(
    family: _families[look.font] ?? _families[fallback]!,
    mono: _families[FontKind.mono]!,
    size: look.size * MarkdownWidgets.pixel,
    lineHeight: look.lineHeight,
    blockSpacing: look.blockSpacing * MarkdownWidgets.pixel,
  );
}
